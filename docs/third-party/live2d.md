# Third-Party Toolchain Provenance

This file records only verified identities and restore policy. Installers, SDK/Core binaries, sample assets, credentials, and license text remain untracked.

## Unity Hub

- Official entry point: `https://unity.com/download`
- Official Windows x64 installer source: `https://public-cdn.cloud.unity3d.com/hub/prod/UnityHubSetup-x64.exe`
- Local restore path: `.local/installers/UnityHubSetup.exe`
- Verified installer version: `3.20.1`
- Authenticode status: `Valid`
- Verified signer subject: `CN=Unity Technologies SF, O=Unity Technologies SF, L=San Francisco, S=California, C=US, SERIALNUMBER=3183233, OID.2.5.4.15=Private Organization, OID.1.3.6.1.4.1.311.60.2.1.2=California, OID.1.3.6.1.4.1.311.60.2.1.3=US`
- SHA-256: `58FD1D3DBB9225E4CEA6EFE85DF5BC419C7AD4E0C6737B945937930E95F9A73E`
- Installed path: `E:\Devs\Unity Hub\Unity Hub.exe`
- Installed version: `3.20.1`
- Installed executable Authenticode status: `Valid`
- Installed executable SHA-256: `561568F2362EECE6DEF884732EECD41304B7936E1635361DD07DD890BDAC60A7`
- Verified uninstall command: `"E:\Devs\Unity Hub\Uninstall Unity Hub.exe" /allusers`
- Status: installed by the user and verified by authoritative file and registry reread.

## Live2D Cubism Editor

- Official download page: `https://www.live2d.com/en/cubism/download/editor/`
- Official release history: `https://docs.live2d.com/en/cubism-editor-manual/new-feature-introduction-title/`
- Current stable release identified from official release history on 2026-08-14: `5.3.03`
- Local restore path: `.local/installers/CubismEditorSetup.exe`
- Downloaded official filename: `Live2D_Cubism_Setup_5.3.03.exe`
- Version evidence: the official filename and Live2D release history identify stable `5.3.03`; the installer has no populated PE ProductVersion field.
- Authenticode status: `Valid`
- Verified signer subject: `CN=Live2D Inc., O=Live2D Inc., L=Shinjuku-ku, S=Tokyo, C=JP`
- Signer certificate thumbprint: `E07324958E45EB35CEBE472DBBF0D9561251EF6A`
- SHA-256: `4D9CA8907E87258C57C19A7AA8395A1C521965D98426DA4E04B107176BE40167`
- Download agreement completed by the user: `2026-08-14`
- Official installation and activation guide: `https://docs.live2d.com/en/cubism-editor-manual/cubism-editor-activation/`
- Recovery path after installation: Windows Settings > Apps > Installed apps > Live2D Cubism > Uninstall; the exact registry `UninstallString` must be reread after installation.
- Installed path: `E:\Devs\Live2D Cubism 5.3\CubismEditor5.exe`
- Installed version: `5.3.03`
- Installed executable Authenticode status: `Valid`
- Installed executable SHA-256: `C5EBB9C76B98DC1A2C2D3ED97F52B2081F10553C6E978571FF092A2668089531`
- Verified uninstall command: `E:\Devs\Live2D Cubism 5.3\uninst.exe`
- First-launch mode: user-confirmed `FREE`; PRO trial not activated.
- Status: installed by the user and verified by authoritative file and registry reread.

## Unity Editor

- Active compatibility trial: `6000.5.8f1`; exact-version policy.
- Installed path: `C:\Program Files\Unity\Hub\Editor\6000.5.8f1\Editor\Unity.exe`
- Product version: `6000.5.8f1_5cb7df797b7d`
- Authenticode status: `Valid`
- Verified signer: Unity Technologies SF
- Installed executable SHA-256: `CDC0EECA135394CDE79A632AA998ACA14B521B58AFE8C2750B009AFF608BE906`
- Required Windows playback engine: present at `Editor\Data\PlaybackEngines\windowsstandalonesupport`.
- Additional WebGL support is installed but is not required by Lanxi Phase 1.
- Minimal batch launch: exit code `0`; engine initialized as `6000.5.8f1`; licensing client ultimately connected and updated successfully.
- Compatibility status: provisional until URP project creation, Cubism R5 import/sample rendering, D3D11 transparent overlay, Windows x64 build, and smoke tests pass.
- Fallback: install official Live2D-tested Unity `6000.3.11f1` if a version-sensitive gate fails.

## Cubism SDK for Unity

- Official SDK page: `https://www.live2d.com/en/sdk/download/unity/`
- Planned local restore path: `.local/sdk/CubismSdkForUnity-5-r.5.unitypackage`
- Planned imported path: `src/LanxiDesktop/Assets/Live2D/`
- Package release, SHA-256, included license filenames, and acceptance date: pending the separate Phase 1 Task 9 user license checkpoint.

## Policy

- The user personally reviews and accepts Unity and Live2D terms, selects license eligibility, signs in, and approves any purchase.
- On first Cubism launch, choose `Start as FREE Version`; do not choose `Start Free Trial of PRO Version` or PRO activation during Phase 1.
- Do not execute a candidate unless its Authenticode signature is valid and its signer matches the expected publisher.
- Keep all installers, SDK/Core files, imported sample assets, and local evidence outside Git.
