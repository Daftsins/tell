# A plugin with its sound in Tell

Here you build Small Echo, an audio plugin whose sound is 13 lines of [Tell](../CARD.md). You change them while your music plays, save, and hear it. When you like it, you build the release. That one is plain C++, and nobody can read your lines in it.

You need a Mac with Apple's chip, Xcode's tools (`xcode-select --install`), CMake (`brew install cmake`) and a DAW.

The commands go into Terminal, one block after the other, in the same window. `page.sh` in `tests/` types them like this, from an empty folder on.

## 1. Get it

In a new folder. Both have to lie beside each other:

```sh
git clone https://github.com/Daftsins/tell.git
git clone --branch v4.4.0 https://github.com/Daftsins/gsdf-sdk.git
```

The first is Tell with the example. The second, the GSDF SDK, makes a plugin of it that a DAW can open.

## 2. Build the one to tune

```sh
cd tell/plugin/example
cmake -S . -B build/tuning -DGSDF_TUNING_CONTROLS=ON
cmake --build build/tuning -j 8
```

The first time it gets Lua from lua.org. Now put it where your DAW looks:

```sh
mkdir -p "$HOME/Library/Audio/Plug-Ins/CLAP" "$HOME/Library/Audio/Plug-Ins/VST3" "$HOME/Library/Audio/Plug-Ins/Components"
cp -R build/tuning/SmallEcho.clap "$HOME/Library/Audio/Plug-Ins/CLAP/"
cp -R build/tuning/SmallEchoVST3.vst3 "$HOME/Library/Audio/Plug-Ins/VST3/"
cp -R build/tuning/SmallEchoAU.component "$HOME/Library/Audio/Plug-Ins/Components/"
```

CLAP, VST3 and AU are the same plugin for different DAWs. One of them is enough.

## 3. Change it and save

Open Small Echo in your DAW and play something through it. At the left are its knobs, at the right its code. Change `* amount` in the last line to `* amount * 2` and press `save`. The echoes are louder at once, in every copy of the plugin.

- The file is `src/sound.tell`. You can also open it in any other editor: a save there counts just as much.
- **A mistake** breaks nothing. The sound goes on as it was, and the line says what is wrong. Write `darkre` in the last line and save:

      There is no `darkre` here. Did you mean `darker`?

- **A remark**, in gray, stands below a line that can be done but maybe wasn't meant so, and the new sound plays all the same.

- **While you type** a list shows the words that fit there, each with what it does and an example. Those of your own C++ parts are in it too. On a new line at the end type `sound = fo`: there is `follow`. Tab writes it.
  - Up and down choose another one, or click it. Escape closes the list. Return never takes a word, it makes a new line.
  - On an empty line press the button `words`, and it shows all that fits. Ctrl-space and option-escape do the same, if your DAW lets them through.
- The first number of a knob, like `300ms`, is for new copies. In a project a knob stays where you put it. If it was never moved, the open window takes the new number.
- A new knob sounds at once, at its first number. Build again and your DAW can turn it too.
- [What a sound may have](../SOUND.md) is on a page of its own.

This build looks for the file on your computer and has its path in it. Never give it away.

## 4. The release

```sh
cmake -S . -B build/release
cmake --build build/release -j 8
```

In `build/release` are `SmallEcho.clap`, `SmallEchoVST3.vst3`, `SmallEchoAU.component` and `SmallEchoApp`, which needs no DAW. They sound exactly like what you tuned, bit for bit. Copy them over the ones from step 2: projects keep their settings.

**To give it to others** you have to sign it with an Apple Developer account and let Apple check it. Without that a Mac refuses it, and nothing here does it for you. Leave the folder `licences` inside: Tell and the SDK ask for that.

## A plugin of your own

Copy the example, beside the two folders:

```sh
cd ../../..
cp -R tell/plugin/example my-delay
rm -rf my-delay/build my-delay/src/tuning my-delay/src/settings.txt
```

Give it names of its own in `CMakeLists.txt`, `src/plugin.cpp`, `src/sound.tell` and `parts/words.lua`. A DAW knows a plugin by them, so choose once and keep them:

| There | For example | What it is |
|---|---|---|
| `Small Echo` | `My Delay` | the name in the DAW |
| `small echo` | `my delay` | the name in its window |
| `SmallEcho` | `MyDelay` | the names of the files |
| `dev.tell.example.smallecho` | `com.example.mydelay` | an address that nobody else has |
| `Tell Examples` | `My Sounds` | who makes it |
| `AU_SUBTYPE Smec` | `AU_SUBTYPE Mydl` | four letters for this plugin |
| `AU_MANUFACTURER Tell` | `AU_MANUFACTURER Mysd` | four letters for you, one of them a capital |

Then build it, and say where Tell is:

```sh
cmake -S my-delay -B my-delay/build/tuning -DGSDF_TUNING_CONTROLS=ON -DTELL_PLUGIN="$PWD/tell/plugin"
cmake --build my-delay/build/tuning -j 8
```

The sound is in `src/sound.tell`, the window in `src/face.h`. The knobs come from the sound by themselves.

**`src/settings.txt`** has a line for each knob your plugin ever had. A saved project finds its knobs by it. The tuning build adds new ones, and you never change it by hand. Keep it with your code: once people have projects with your plugin, those are lost without it.

## A part in C++

`warm` in the example is a word made of C++: `parts/warm.h` does it, `parts/words.lua` names it. Put your own beside it, and use it in the sound like any word. It runs while you tune and in the release. How to write one: [A word made of C++](../KIT.md#a-word-made-of-c).

## A core of your own

What several of your plugins share, like their look, a licence or parts in C++, can stay in a private folder. No plugin names it. `tests/core` is a small made-up one:

```sh
cmake -S tell/plugin/example -B with-a-core -DGSDF_CORE_DIR="$PWD/tell/plugin/tests/core"
cmake --build with-a-core -j 8
```

It has `gsdf-core.cmake`, which says where the rest is. Each of the three may be missing: `plugin_core/look.h` changes colors and sizes, `plugin_core/licence.h` decides whether the plugin may run in full, and the folder `TELL_PARTS` is like `parts`.

## Your DAW and the keys

Click into the code before you type. A DAW may keep some keys for itself, so there is a `save` button too.

In REAPER letters, return, delete, cmd-C, cmd-V and cmd-S go into the code, but **space plays the project**. To change that, click `+` on top of the plugin's window and choose `Send all keyboard input to plug-in`. After a click on a track, space plays again.

For the list of words in REAPER:

| Key | As it is | With `Send all keyboard input to plug-in` |
|---|---|---|
| letters, tab, return, up, down | work | work |
| escape | closes the whole window of the plugin. What you typed stays | closes the list |
| option-escape | closes the window too | brings the list |
| ctrl-space | does nothing | does nothing |
| the button `words` | works | works |

Without escape the list closes when you click into the code or type on.

## What was tried

- On a Mac with Apple's chip: the CLAP and the VST3 in REAPER 7.68, with three copies, saved projects, bounces and a newer version of the plugin.
- The AU in Apple's own test, and in REAPER too.
- The keys in the CLAP in REAPER, pressed by a program and not by a hand.
- The release for Macs with an Intel processor, on this Mac through Rosetta.
- **Not tried:** a real Intel Mac, a macOS older than the one here (it is built for 13 and later), and other DAWs.
- **Windows:** the release, built with Visual Studio 2022 on one of GitHub's computers: the same bits as on a Mac, clap-validator, pluginval, and REAPER 7.68 with three copies, saved, opened again and bounced. It ran by itself, and nobody has looked at its window there yet. The tuning build is only for a Mac.
