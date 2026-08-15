[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

$repositoryRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$scriptPath = Join-Path $repositoryRoot `
    'scripts\verification\Test-LanxiPhase1Performance.ps1'
if (!(Test-Path -LiteralPath $scriptPath -PathType Leaf)) {
    throw "Performance script does not exist: $scriptPath"
}

$source = [System.IO.File]::ReadAllText($scriptPath)
$tokens = $null
$parseErrors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile(
    $scriptPath,
    [ref] $tokens,
    [ref] $parseErrors)
if ($parseErrors.Count -gt 0) {
    throw "Performance script has parse errors: $($parseErrors.Message -join '; ')"
}

$required = @(
    '[int] $DurationSeconds = 600',
    '600MB',
    '5.0',
    '29.0',
    '27',
    '0.95',
    'LANXI_METRICS',
    '[System.IO.FileShare]::ReadWrite',
    '$sample = [pscustomobject][ordered]@{',
    '$windows.Add([pscustomobject][ordered]@{',
    'phase-1-performance.json',
    '--lanxi-target-process=LanxiPhase1Target',
    '--lanxi-mode=FullClickThrough',
    'SetThreadDpiAwarenessContext',
    'Canary',
    'finally',
    '[Nullable[int]] $VSyncCount',
    '[Nullable[int]] $TargetFrameRate',
    '[string] $EvidenceFileName = ''phase-1-performance.json''',
    '--lanxi-vsync=',
    '--lanxi-target-fps=',
    'LANXI_CONFIG',
    'DurationSeconds -eq 600'
)
foreach ($value in $required) {
    if (!$source.Contains($value)) {
        throw "Missing contract: $value"
    }
}

if ($source -match 'MainWindowTitle|ChatGPT|Codex') {
    throw 'The performance gate must operate only on the safe target.'
}
$pairedPacingGuards = @(
    $ast.FindAll({
            param($node)

            if (!($node -is [System.Management.Automation.Language.IfStatementAst]) -or
                $node.Clauses.Count -ne 1 -or $null -ne $node.ElseClause) {
                return $false
            }

            $condition = $node.Clauses[0].Item1
            if ($condition.PipelineElements.Count -ne 1 -or
                !($condition.PipelineElements[0] -is
                    [System.Management.Automation.Language.CommandExpressionAst])) {
                return $false
            }
            $comparison = $condition.PipelineElements[0].Expression
            if (!($comparison -is
                    [System.Management.Automation.Language.BinaryExpressionAst]) -or
                $comparison.Operator -ne
                    [System.Management.Automation.Language.TokenKind]::Ine -or
                $comparison.Left.Extent.Text -ne '$hasVSyncCount' -or
                $comparison.Right.Extent.Text -ne '$hasTargetFrameRate') {
                return $false
            }

            $body = $node.Clauses[0].Item2
            if ($body.Statements.Count -ne 1 -or
                !($body.Statements[0] -is
                    [System.Management.Automation.Language.ThrowStatementAst])) {
                return $false
            }
            $throwPipeline = $body.Statements[0].Pipeline
            if ($throwPipeline.PipelineElements.Count -ne 1 -or
                !($throwPipeline.PipelineElements[0] -is
                    [System.Management.Automation.Language.CommandExpressionAst])) {
                return $false
            }
            $throwExpression = $throwPipeline.PipelineElements[0].Expression
            $throwExpression -is
                [System.Management.Automation.Language.StringConstantExpressionAst] -and
                $throwExpression.Value -eq
                    'VSyncCount and TargetFrameRate must be supplied together.'
        }, $true)
)
if ($pairedPacingGuards.Count -ne 1) {
    throw 'Pacing values must be paired.'
}

$pacingPresenceAssignments = @(
    $ast.FindAll({
            param($node)
            $node -is
                [System.Management.Automation.Language.AssignmentStatementAst] -and
            (($node.Left.Extent.Text -eq '$hasVSyncCount' -and
                $node.Right.Extent.Text -eq '$null -ne $VSyncCount') -or
             ($node.Left.Extent.Text -eq '$hasTargetFrameRate' -and
                $node.Right.Extent.Text -eq '$null -ne $TargetFrameRate'))
        }, $true)
)
if ($pacingPresenceAssignments.Count -ne 2) {
    throw 'Pacing override presence must be detected without nullable-member access.'
}

$pairedOverrideAssignments = @(
    $ast.FindAll({
            param($node)
            $node -is
                [System.Management.Automation.Language.AssignmentStatementAst] -and
            $node.Left.Extent.Text -eq '$script:HasPacingOverride' -and
            $node.Right.Extent.Text -eq
                '$hasVSyncCount -and $hasTargetFrameRate'
        }, $true)
)
if ($pairedOverrideAssignments.Count -ne 1) {
    throw 'Pacing override presence must require both supplied values.'
}

$overrideArgumentGuards = @(
    $ast.FindAll({
            param($node)
            if (!($node -is [System.Management.Automation.Language.IfStatementAst]) -or
                $node.Clauses.Count -ne 1 -or $null -ne $node.ElseClause -or
                $node.Clauses[0].Item1.Extent.Text -ne '$script:HasPacingOverride') {
                return $false
            }
            $bodyText = $node.Clauses[0].Item2.Extent.Text
            $bodyText.Contains('--lanxi-vsync=') -and
                $bodyText.Contains('--lanxi-target-fps=')
        }, $true)
)
if ($overrideArgumentGuards.Count -ne 1) {
    throw 'Pacing override arguments must be guarded by paired presence.'
}

$evidenceFileParameters = @(
    $ast.ParamBlock.Parameters | Where-Object {
        $_.Name.VariablePath.UserPath -eq 'EvidenceFileName'
    }
)
$evidenceFileValidation = @(
    $evidenceFileParameters.Attributes | Where-Object {
        $_ -is [System.Management.Automation.Language.AttributeAst] -and
        $_.TypeName.FullName -eq 'ValidatePattern' -and
        $_.PositionalArguments.Count -eq 1 -and
        $_.PositionalArguments[0] -is
            [System.Management.Automation.Language.StringConstantExpressionAst] -and
        $_.PositionalArguments[0].Value -eq '^phase-1-[A-Za-z0-9.-]+\.json$'
    }
)
if ($evidenceFileParameters.Count -ne 1 -or
    $evidenceFileValidation.Count -ne 1) {
    throw 'Evidence filename must be constrained to the local evidence namespace.'
}

function Invoke-PerformanceHarnessContract {
    param(
        [Parameter(Mandatory = $true)][string] $MissingExecutablePath,
        [AllowEmptyCollection()]
        [string[]] $HarnessArguments
    )

    $arguments = @(
        '-NoProfile',
        '-ExecutionPolicy', 'Bypass',
        '-File', $scriptPath,
        '-ExecutablePath', $MissingExecutablePath
    )
    $arguments += $HarnessArguments
    $previousErrorActionPreference = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue'
        $output = & powershell.exe @arguments 2>&1
        $exitCode = $LASTEXITCODE
    }
    finally {
        $ErrorActionPreference = $previousErrorActionPreference
    }
    [pscustomobject]@{
        ExitCode = $exitCode
        Output = ($output | Out-String)
    }
}

$missingExecutablePath = Join-Path $repositoryRoot (
    '.local\\contract-missing-' + [Guid]::NewGuid().ToString('N') + '.exe')
$defaultInvocation = Invoke-PerformanceHarnessContract `
    -MissingExecutablePath $missingExecutablePath `
    -HarnessArguments @()
if ($defaultInvocation.ExitCode -eq 0 -or
    $defaultInvocation.Output -match 'HasValue|PropertyNotFoundStrict' -or
    $defaultInvocation.Output -notmatch 'Cannot find path') {
    throw 'Omitted pacing values must reach missing-executable validation.'
}

$oneSidedInvocation = Invoke-PerformanceHarnessContract `
    -MissingExecutablePath $missingExecutablePath `
    -HarnessArguments @('-VSyncCount', '0')
if ($oneSidedInvocation.ExitCode -eq 0 -or
    $oneSidedInvocation.Output -notmatch
        'VSyncCount and TargetFrameRate must be supplied together.') {
    throw 'One-sided pacing input must fail closed before path validation.'
}

$fullGateInvocation = Invoke-PerformanceHarnessContract `
    -MissingExecutablePath $missingExecutablePath `
    -HarnessArguments @('-VSyncCount', '0', '-TargetFrameRate', '30')
if ($fullGateInvocation.ExitCode -eq 0 -or
    $fullGateInvocation.Output -notmatch
        'The full gate must use production frame-pacing defaults.') {
    throw 'The full gate must reject supplied pacing overrides before path validation.'
}

[pscustomobject]@{
    Result = 'Passed'
    ScriptPath = $scriptPath
    RequiredContracts = $required.Count
}
