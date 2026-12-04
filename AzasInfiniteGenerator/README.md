# Aza's Infinite Generator

A single-player wilderness generator for Project Zomboid by Azakaela Redfire. Change the seed to explore different forests, lakes, clearings and roads. In the main-menu editor you can paint terrain, vegetation, paths and building outlines, then save your design for a new game.

## Start a world

Enable ZombieBuddy and Aza's Infinite Generator. Approve the generator's Java module and restart if ZombieBuddy prompts you. Start a fresh single-player Custom Sandbox and choose Aza's Infinite Generator. The default world is wilderness. Wilderness roads and anything you paint yourself work independently of generated towns.

## Experimental towns

Open World settings, select Towns and enable **Generate towns (experimental)** to add settlements and building interiors. Some layouts and furnishings are rough. Town links and roadside hamlets need the town switch as well as their own settings. Existing combined worlds keep their frozen recipe. Use a new save for the wilderness default.

## Build and compatibility

Release 0.15.0 was compiled and regression-tested with Project Zomboid 42.22.2. No live playtest is recorded for this build. The Workshop package contains the core generator. Optional Viewpoint Hills sources remain separate.

Use Python 3, the installed game's Java runtime, its projectzomboid.jar and ZombieBuddy.jar, and the Eclipse Java compiler (ECJ). From the source directory run:

    python tools/build.py --game "PATH/ProjectZomboid" --compiler "PATH/ecj.jar" --core-only --test

## Attribution

If you share the mod or build on its code, please credit **Azakaela Redfire** and link back to this project. The original terrain generator and town generator were developed by Azakaela as Infinite XYZ / Infinite Wilderness and Living Commons. See common/CREDITS.txt for third-party credits.
