# SHADOW SHOOTER — Android Offline V1

A Godot 4 Android-first 3D shooter project.

## Included in this V1
- Landscape mobile layout
- Touch virtual joystick
- Right-side touch drag camera look
- TPP and FPP camera switching
- Fire, reload and jump buttons
- Health and ammo HUD
- Training Ground with breakable targets
- Team Deathmatch with basic AI opponents
- Survival mode with increasing waves
- Simple 3D arena, cover and lighting
- Keyboard/mouse support for editor testing

## Open the project
1. Install Godot 4.x Standard (not .NET): https://godotengine.org/download/
2. Extract the ZIP.
3. Open Godot Project Manager → Import.
4. Select the extracted `project.godot`.
5. Open and press F6/F5.

## Android APK build
1. In Godot, install matching Export Templates: Editor → Manage Export Templates.
2. Install Android SDK/JDK as described in Godot's official Android export guide:
   https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html
3. Editor → Manage Export Templates, then Project → Export → Add Android.
4. Set package name, e.g. `com.shadowboss.shadowshooter`.
5. For local testing, configure a debug keystore and export APK.
6. For release distribution, create and securely store your own release keystore.

## GitHub Actions
A workflow file is included under `.github/workflows/android.yml`. It uses Godot's official export templates and Android SDK setup. Review/update action versions and secrets before using it. APK signing requires your own keystore and credentials.

## Important scope notes
This is an offline playable V1 foundation, not a finished commercial game. TDM and Survival use simple prototype AI; there is no online multiplayer, matchmaking, account backend, anti-cheat, advanced animations, or production art yet. Those require separate development and testing. Test on real Android devices before release.

## Performance
The Compatibility renderer is selected for broader Android support. Graphics are deliberately simple and will need device testing and optimization.


## Ranked mode (prototype)
- Ranked TDM: 3-minute match, first to 10 eliminations wins; otherwise score decides.
- Win: +35 rank points plus elimination bonus.
- Loss: rank-point deduction, reduced by eliminations.
- Rank points are saved locally on the device.
- Rank map/profile shows progression and match stats.

Original rank ladder inspired by familiar competitive tier systems:
Rookie I-III → Bronze I-III → Silver I-III → Gold I-IV → Platinum I-IV → Diamond I-IV → Heroic → Elite Heroic → Master.

Important: this is a local prototype ranking system. Online authoritative result validation, anti-cheat, cross-device accounts, server-side rank saving, ranked matchmaking, seasonal resets, and full ranked map rotation are not implemented. Online ranks should not be treated as secure until those server systems exist.

- Ranked Survival: survive waves; reaching wave 10 grants a ranked win, while elimination deducts points.
