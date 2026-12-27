# C++ syntax check (Windows)

Run on J's Windows machine before shipping any C++ change.

1. Configure:
   cmake -S . -B build -G "Visual Studio 17 2022" -A x64
2. Build:
   cmake --build build --config Release
3. Confirm no errors and that bin/HadesCoopGame.dll exists.