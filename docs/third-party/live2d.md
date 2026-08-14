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

- Active Phase 1 baseline: `6000.5.8f1`; exact-version policy.
- Installed path: `C:\Program Files\Unity\Hub\Editor\6000.5.8f1\Editor\Unity.exe`
- Product version: `6000.5.8f1_5cb7df797b7d`
- Authenticode status: `Valid`
- Verified signer: Unity Technologies SF
- Installed executable SHA-256: `CDC0EECA135394CDE79A632AA998ACA14B521B58AFE8C2750B009AFF608BE906`
- Required Windows playback engine: present at `Editor\Data\PlaybackEngines\windowsstandalonesupport`.
- Additional WebGL support is installed but is not required by Lanxi Phase 1.
- Minimal batch launch: exit code `0`; engine initialized as `6000.5.8f1`; licensing client ultimately connected and updated successfully.
- Compatibility status: Cubism R5 now compiles and loads its Koharu scene through the repository-owned compatibility patch described below. Windows x64 build and bounded smoke evidence remain pending.
- Installed inactive fallback: Unity `6000.3.11f1` at `C:\Program Files\Unity\Hub\Editor\6000.3.11f1\Editor\Unity.exe`; installed executable SHA-256 `CFAE9A4460EF379A69C6EC7EC9E010A42D4D020263D5F11DE1E20F9C96BE12A5`. It remains available but is not the active project baseline.

## Cubism SDK for Unity

- Official SDK page: `https://www.live2d.com/en/sdk/download/unity/`
- Package channel: stable URP release; not beta and not BiRP.
- Verified package release: `5-r.5` (`2026-04-02`).
- Local restore path: `.local/sdk/CubismSdkForUnity-5-r.5.unitypackage`
- File size: `20,780,340` bytes.
- SHA-256: `C9AC920B3A7359DC9EBE4EC0E9AD3C50367D615BDAEBA3FC028141E90D45A0A1`
- Version evidence: package `Assets/Live2D/Cubism/CHANGELOG.md` begins its applicable release section with `5-r.5` dated `2026-04-02`.
- Included top-level notices: `Assets/Live2D/Cubism/LICENSE.md`, `Assets/Live2D/Cubism/NOTICE.md`, and `Assets/Live2D/Cubism/NOTICE.ja.md`.
- Included native-plugin notices: `Assets/Live2D/Cubism/Plugins/LICENSE.md`, `Assets/Live2D/Cubism/Plugins/README.md`, and `Assets/Live2D/Cubism/Plugins/README.ja.md`.
- Download agreement completed by the user: `2026-08-14`.
- Imported path: `src/LanxiDesktop/Assets/Live2D/` (local and Git-ignored).
- Official Phase 1 sample gate: exactly one package prefab at `Assets/Live2D/Cubism/Samples/Models/Koharu/Koharu.prefab`.
- Package-declared Unity development environments: `6000.3.11f1` and `6000.0.71f1`; this is not an upstream declaration of Unity 6.5 support.
- Unity `6000.5.8f1` unmodified import result: seven SDK editor-script `CS0619` errors because `Object.GetInstanceID()` and `AssetDatabase.GetAssetPath(int)` became obsolete errors.
- Local compatibility policy: `third-party-patches/CubismSdkForUnity-5-r.5-unity-6.5.patch` replaces the obsolete asset-path overload and derives Cubism's required legacy 32-bit motion identifier from the persistent asset GUID plus local file ID using a defined FNV-1a transform. It does not cast `EntityId`, use `EntityId.GetHashCode()`, or change Cubism runtime/Core bytes.
- Reproducible restore: after importing the exact verified package, run `scripts/restore/Apply-CubismUnity65Compatibility.ps1`. The script validates release `5-r.5`, applies the patch once, recognizes an already-patched tree, and fails closed on any other vendor state.
- Unity `6000.5.8f1` verified result after compatibility: scene generation succeeded; EditMode `31/31` and PlayMode `1/1` passed; no `DllNotFoundException` or `EntryPointNotFoundException` appeared in the PlayMode log.

## Policy

- The user personally reviews and accepts Unity and Live2D terms, selects license eligibility, signs in, and approves any purchase.
- On first Cubism launch, choose `Start as FREE Version`; do not choose `Start Free Trial of PRO Version` or PRO activation during Phase 1.
- Do not execute a candidate unless its Authenticode signature is valid and its signer matches the expected publisher.
- Keep all installers, SDK/Core files, imported sample assets, and local evidence outside Git.
