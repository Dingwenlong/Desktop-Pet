[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$repositoryRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$scriptPath = Join-Path $repositoryRoot `
    'scripts\verification\Test-LanxiPhase1PacingMatrix.ps1'
if (!(Test-Path -LiteralPath $scriptPath -PathType Leaf)) {
    throw "Pacing matrix does not exist: $scriptPath"
}

$source = [System.IO.File]::ReadAllText($scriptPath)
$tokens = $null
$parseErrors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile(
    $scriptPath,
    [ref] $tokens,
    [ref] $parseErrors)
if ($parseErrors.Count -gt 0) {
    throw "Pacing matrix has parse errors: $($parseErrors.Message -join '; ')"
}

$required = @(
    'Test-LanxiPhase1Performance.ps1',
    'phase-1-pacing-matrix.json',
    'LanxiPhase1Target',
    'FullClickThrough',
    '20',
    '29.0',
    '5.0',
    '27',
    '0.90',
    'selectedCandidate',
    'Diagnostic',
    'executableSha256'
)
foreach ($value in $required) {
    if (!$source.Contains($value)) {
        throw "Missing pacing-matrix contract: $value"
    }
}
if ($source -match 'MainWindowTitle|ChatGPT|Codex') {
    throw 'The pacing matrix must operate only on the safe target.'
}

$executableHashAssignments = @(
    $ast.FindAll({
            param($node)
            if (!($node -is
                    [System.Management.Automation.Language.AssignmentStatementAst]) -or
                $node.Left.Extent.Text -ne '$executableSha256') {
                return $false
            }
            $normalizedRight = (
                $node.Right.Extent.Text -replace '[\s`]+', ' ').Trim()
            $normalizedRight -eq
                '(Get-FileHash -LiteralPath $resolvedExecutable -Algorithm SHA256).Hash'
        }, $true)
)
$pacingCaseFunctions = @(
    $ast.FindAll({
            param($node)
            $node -is
                [System.Management.Automation.Language.FunctionDefinitionAst] -and
            $node.Name -eq 'Invoke-PacingCase'
        }, $true)
)
if ($pacingCaseFunctions.Count -ne 1) {
    throw 'The pacing matrix must have one executable case runner.'
}
$caseHashGuards = @(
    $pacingCaseFunctions[0].Body.FindAll({
            param($node)
            if (!($node -is [System.Management.Automation.Language.IfStatementAst]) -or
                $node.Clauses.Count -ne 1 -or $null -ne $node.ElseClause) {
                return $false
            }
            $conditionText = (
                $node.Clauses[0].Item1.Extent.Text -replace '\s+', ' ').Trim()
            $body = $node.Clauses[0].Item2
            $conditionText -eq (
                '!$caseEvidence.PSObject.Properties[''executableSha256''] -or ' +
                '![string]::Equals( [string] $caseEvidence.executableSha256, ' +
                '$executableSha256, ' +
                '[System.StringComparison]::OrdinalIgnoreCase)') -and
                $body.Statements.Count -eq 1 -and
                $body.Statements[0] -is
                    [System.Management.Automation.Language.ThrowStatementAst]
        }, $true)
)
$caseResultAssignments = @(
    $pacingCaseFunctions[0].Body.FindAll({
            param($node)
            $node -is
                [System.Management.Automation.Language.AssignmentStatementAst] -and
            $node.Left.Extent.Text -eq '$result' -and
            $node.Right.Extent.Text -match
                '(?m)^\s*executableSha256\s*=\s*\$caseEvidence\.executableSha256\s*$'
        }, $true)
)
$matrixAssignments = @(
    $ast.FindAll({
            param($node)
            $node -is
                [System.Management.Automation.Language.AssignmentStatementAst] -and
            $node.Left.Extent.Text -eq '$matrix' -and
            $node.Right.Extent.Text -match
                '(?m)^\s*executableSha256\s*=\s*\$executableSha256\s*$'
        }, $true)
)
$caseInvocations = @(
    $ast.FindAll({
            param($node)
            $node -is [System.Management.Automation.Language.CommandAst] -and
            $node.GetCommandName() -eq 'Invoke-PacingCase'
        }, $true)
)
$matrixPathAssignments = @(
    $ast.FindAll({
            param($node)
            if (!($node -is
                    [System.Management.Automation.Language.AssignmentStatementAst]) -or
                $node.Left.Extent.Text -ne '$matrixPath') {
                return $false
            }
            if (!($node.Parent -is
                    [System.Management.Automation.Language.NamedBlockAst]) -or
                $node.Parent.Parent -ne $ast) {
                return $false
            }
            $normalizedRight = (
                $node.Right.Extent.Text -replace '[\s`]+', ' ').Trim()
            $normalizedRight -eq (
                "Join-Path `$evidenceDirectory 'phase-1-pacing-matrix.json'")
        }, $true)
)
$rootEvidenceInvalidations = @(
    $ast.FindAll({
            param($node)
            if (!($node -is
                    [System.Management.Automation.Language.IfStatementAst]) -or
                $node.Clauses.Count -ne 1 -or $null -ne $node.ElseClause) {
                return $false
            }
            if (!($node.Parent -is
                    [System.Management.Automation.Language.NamedBlockAst]) -or
                $node.Parent.Parent -ne $ast) {
                return $false
            }
            $testPathCommands = @(
                $node.Clauses[0].Item1.FindAll({
                        param($child)
                        $child -is
                            [System.Management.Automation.Language.CommandAst] -and
                        $child.GetCommandName() -eq 'Test-Path' -and
                        (($child.Extent.Text -replace '\s+', ' ').Trim()) -eq
                            'Test-Path -LiteralPath $matrixPath -PathType Leaf'
                    }, $true)
            )
            $removeCommands = @(
                $node.Clauses[0].Item2.FindAll({
                        param($child)
                        $child -is
                            [System.Management.Automation.Language.CommandAst] -and
                        $child.GetCommandName() -eq 'Remove-Item' -and
                        (($child.Extent.Text -replace '\s+', ' ').Trim()) -eq
                            'Remove-Item -LiteralPath $matrixPath -Force'
                    }, $true)
            )
            $testPathCommands.Count -eq 1 -and $removeCommands.Count -eq 1
        }, $true)
)
if ($executableHashAssignments.Count -ne 1 -or
    $caseInvocations.Count -ne 2 -or
    @($caseInvocations | Where-Object {
            $_.Extent.StartOffset -le
                $executableHashAssignments[0].Extent.EndOffset
        }).Count -ne 0 -or
    $caseHashGuards.Count -ne 1 -or
    $caseResultAssignments.Count -ne 1 -or
    $matrixAssignments.Count -ne 1) {
    throw 'Every matrix case and the matrix root must bind to the resolved executable SHA-256.'
}
if ($matrixPathAssignments.Count -ne 1 -or
    $rootEvidenceInvalidations.Count -ne 1 -or
    $matrixPathAssignments[0].Extent.EndOffset -gt
        $rootEvidenceInvalidations[0].Extent.StartOffset -or
    @($caseInvocations | Where-Object {
            $_.Extent.StartOffset -le
                $rootEvidenceInvalidations[0].Extent.EndOffset
        }).Count -ne 0) {
    throw 'A stale matrix root must be invalidated before any case executes.'
}

[pscustomobject]@{
    Result = 'Passed'
    ScriptPath = $scriptPath
    RequiredContracts = $required.Count
}
