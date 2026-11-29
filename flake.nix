{
  description = "The Doki Doki Literature Club themes for kitty, btop, matplotlib, Claude Code, opencode and Super Productivity, light and dark";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    ddlc-palette = {
      url = "github:rokokol/ddlc-palette";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      ddlc-palette,
    }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});

      # generate.sh merges and packs the vendored fonts with fonttools, which needs brotli for
      # WOFF2, and measures the openings of the merged glyphs on a raster with numpy and scipy;
      # it draws the polka-dot GIFs with Pillow. The shell and the checks take the same
      # environment
      generatorPython =
        pkgs:
        pkgs.python3.withPackages (p: [
          p.fonttools
          p.brotli
          p.numpy
          p.pillow
          p.scipy
        ]);

      # The Nerd Fonts release archive of Departure Mono, with the font's and the icons' licences.
      # nixpkgs fetches it by hash, so the lock pins it like the palette
      nerdDeparture = pkgs: pkgs.nerd-fonts.departure-mono.src;

      # Mya Nunito, merged once per change to its own inputs. generate.sh copies it from here in
      # dist-is-current instead of merging again, so that check holds dist/ to it byte for byte
      myaNunito =
        pkgs:
        pkgs.runCommand "mya-nunito-merge" { nativeBuildInputs = [ (generatorPython pkgs) ]; } ''
          mkdir $out
          python3 ${fontSrc}/src/mya-nunito.py ${fontSrc}/vendor $out
        '';

      # Each piece isolated, so a README edit doesn't rebuild anything
      generator = builtins.path {
        name = "generate.sh";
        path = ./generate.sh;
      };
      installer = builtins.path {
        name = "install.sh";
        path = ./install.sh;
      };
      dist = builtins.path {
        name = "ddlc-themes-dist";
        path = ./dist;
      };
      # The club's frames, which generate.sh embeds in ddlc-dokis.css
      assetsDir = builtins.path {
        name = "ddlc-themes-assets";
        path = ./assets;
      };
      # What generate.sh reads beside itself: the stylesheet and script sources, and the
      # vendored font it copies into dist/
      srcDir = builtins.path {
        name = "ddlc-themes-src";
        path = ./src;
      };
      vendorDir = builtins.path {
        name = "ddlc-themes-vendor";
        path = ./vendor;
      };
      versionFile = builtins.path {
        name = "VERSION";
        path = ./VERSION;
      };
      testsDir = builtins.path {
        name = "ddlc-themes-tests";
        path = ./tests;
      };
      checkSh = builtins.path {
        name = "check-sh.sh";
        path = ./check-sh.sh;
      };
      completionsDir = builtins.path {
        name = "ddlc-themes-completions";
        path = ./completions;
      };
      # What src/mya-nunito.py reads: itself, the raster measure beside it, and the three
      # vendored fonts with their licences. An edit anywhere else in src/ or vendor/ keeps this
      # hash, so the slow merge does not run again for a stylesheet or a picture
      fontSrc = nixpkgs.lib.fileset.toSource {
        root = ./.;
        fileset = nixpkgs.lib.fileset.unions [
          ./src/mya-nunito.py
          ./src/glyph_openings.py
          ./vendor/nunito
          ./vendor/noto-sans
          ./vendor/noto-sans-math
        ];
      };
      # The files of dist/ that the merge writes
      myaNunitoFiles = nixpkgs.lib.fileset.fileFilter (
        f: nixpkgs.lib.hasPrefix "MyaNunito" f.name
      ) ./dist;
      # The files of dist/ that each mode of tests/mya-nunito.py reads: the merged fonts for the
      # slow one; the report that declares them, the kit and the report with their heading
      # stacks, and the matplotlib styles that name the static family for the fast one, so a
      # stylesheet edit does not measure the fonts again
      distMyaNunito = nixpkgs.lib.fileset.toSource {
        root = ./dist;
        fileset = myaNunitoFiles;
      };
      distFontStacks = nixpkgs.lib.fileset.toSource {
        root = ./dist;
        fileset = nixpkgs.lib.fileset.unions [
          ./dist/ddlc-ui.css
          ./dist/ddlc-report.css
          ./dist/slidev/styles/index.css
          ./dist/ddlc.mplstyle
          ./dist/ddlc-dark.mplstyle
        ];
      };
      # The Nix sources, for nix-lint: an edit to anything else keeps this hash
      nixFiles = nixpkgs.lib.fileset.toSource {
        root = ./.;
        fileset = nixpkgs.lib.fileset.fileFilter (f: f.hasExt "nix") ./.;
      };
      testMyaNunito = builtins.path {
        name = "mya-nunito.py";
        path = ./tests/mya-nunito.py;
      };
      # The one source of version: VERSION at the repo root, read by the package, printed
      # by install.sh -v, asserted against CHANGELOG.md by CI
      version = nixpkgs.lib.fileContents versionFile;

      schemes = ddlc-palette.lib.dist.base16;
      # The base16 schemes carry sixteen slots; the themes with more roles than that name
      # palette colours directly, out of the flat name=HEX form
      palette = ddlc-palette.lib.dist.env;
    in
    {
      # The rendered themes as paths, so a consumer names an app and a variant instead of a
      # filename. There is deliberately no module behind them: readFile or a source = is the
      # whole integration
      #   kitty.extraConfig = builtins.readFile ddlc-terminal-themes.lib.kitty.dark;
      # Both applications read a theme out of ~/.config, so the module is the two settings that
      # name it — which is the half a consumer keeps getting wrong. lib below stays for a
      # configuration that would rather place the files itself
      # homeModules is the name the flake schema knows; homeManagerModules is what most
      # consumers still write, so both point at the same module
      homeModules.default = import ./nix/module.nix { inherit self; };
      homeManagerModules.default = self.homeModules.default;

      lib = {
        kitty = {
          light = ./dist/ddlc-kitty-light.conf;
          dark = ./dist/ddlc-kitty-dark.conf;
        };
        btop = {
          light = ./dist/ddlc-btop-light.theme;
          dark = ./dist/ddlc-btop-dark.theme;
        };
        # The filenames are the API — plt.style.use("ddlc"), import ddlc_cmaps — so keep them
        # when placing these
        matplotlib = {
          light = ./dist/ddlc.mplstyle;
          dark = ./dist/ddlc-dark.mplstyle;
          cmaps = ./dist/ddlc_cmaps.py;
        };
        # Everything that is not a terminal reads one table of roles. Each stylesheet is one
        # file with both variants; tokens is the roles alone, for a theme with its own
        # palette and selectors
        tokens = ./dist/ddlc-tokens.css;
        ui = ./dist/ddlc-ui.css;
        report = ./dist/ddlc-report.css;
        # A letter cannot use var(), so it reads literal styles out of this JSON
        mail = ./dist/ddlc-mail.json;
        # The syntax colours per variant, for an editor theme
        syntax = ./dist/ddlc-syntax.json;
        # The roles as hexes per variant and the paper's grid, for a theme without CSS
        roles = ./dist/ddlc-roles.json;
        js = {
          theme = ./dist/ddlc-theme.js;
          cloud = ./dist/ddlc-cloud.js;
        };
        font = ./dist/DepartureMono-Regular.woff2;
        # Nunito, every script and weight, as it comes
        nunito = {
          regular = ./dist/Nunito.woff2;
          italic = ./dist/Nunito-Italic.woff2;
        };
        # Nunito with the Greek and mathematics it lacks, from Noto: the prose and the fallback
        # headings of the report. Variable TTF for a system; the static weights, a family of
        # their own named Mya Nunito Static, for matplotlib, which reads no variation axis.
        # They are the committed files, not the merge derivation: a consumer reads them with no
        # build, and dist-is-current holds them to the merge byte for byte
        mya-nunito = {
          regular = ./dist/MyaNunito.woff2;
          italic = ./dist/MyaNunito-Italic.woff2;
          ttf = {
            regular = ./dist/MyaNunito.ttf;
            italic = ./dist/MyaNunito-Italic.ttf;
          };
          static = {
            regular = ./dist/MyaNunitoStatic-Regular.ttf;
            medium = ./dist/MyaNunitoStatic-Medium.ttf;
            bold = ./dist/MyaNunitoStatic-Bold.ttf;
            black = ./dist/MyaNunitoStatic-Black.ttf;
            italic = ./dist/MyaNunitoStatic-Italic.ttf;
            medium-italic = ./dist/MyaNunitoStatic-MediumItalic.ttf;
            bold-italic = ./dist/MyaNunitoStatic-BoldItalic.ttf;
            black-italic = ./dist/MyaNunitoStatic-BlackItalic.ttf;
          };
        };
        # Departure Mono with the Nerd Fonts icons, for code that shows them
        nerd = ./dist/DepartureMonoNerdFontMono-Regular.woff2;
        # The club: the four girls and the motion a page or a login screen shows them with,
        # generated from one profile. css carries the frames, js fills a container, qml holds
        # the numbers for Qt Quick, and assets are the eight frames for a surface that draws
        # them itself
        dokis = {
          css = ./dist/ddlc-dokis.css;
          js = ./dist/ddlc-dokis.js;
          qml = ./dist/ddlc-dokis.qml;
          assets = ./assets/stickers;
        };

        # The polka-dot paper as a looping picture per variant: a tile that repeats, at one and
        # two device pixels per CSS pixel, and a whole screen for a surface that stretches its
        # picture, as a GIF and as a far smaller WebP of the same pixels
        polka = {
          dark = {
            tile = ./dist/ddlc-polka-dark.gif;
            tile-2x = ./dist/ddlc-polka-dark-2x.gif;
            screen = ./dist/ddlc-polka-dark-1920x1080.gif;
            screen-webp = ./dist/ddlc-polka-dark-1920x1080.webp;
          };
          light = {
            tile = ./dist/ddlc-polka-light.gif;
            tile-2x = ./dist/ddlc-polka-light-2x.gif;
            screen = ./dist/ddlc-polka-light-1920x1080.gif;
            screen-webp = ./dist/ddlc-polka-light-1920x1080.webp;
          };
        };
        claude-code = {
          light = ./dist/ddlc-claude-code-light.json;
          dark = ./dist/ddlc-claude-code-dark.json;
        };
        # One file, both variants: opencode reads {dark, light} out of each value itself
        opencode = ./dist/ddlc-opencode.json;
        # One stylesheet, both variants, uploaded in the app's own settings
        super-productivity = ./dist/ddlc-super-productivity.css;
        # A deck: a Slidev theme directory that a slides.md points `theme:` at. It carries the
        # stylesheet, the Shiki theme, the faces and the layouts
        slidev = ./dist/slidev;
      };

      # A page laid out the way the DDLC web pages are: the bar, three columns of tools, stage
      # and readouts, cards. Its README says how to vendor the kit into it
      templates.app = {
        path = ./templates/app;
        description = "A page on the DDLC web kit: the bar, three columns and cards";
      };

      packages = forAllSystems (pkgs: {
        default =
          pkgs.runCommand "ddlc-themes-${version}"
            {
              meta = {
                description = "The Doki Doki Literature Club themes for kitty, btop, matplotlib, Claude Code, opencode and Super Productivity";
                homepage = "https://github.com/rokokol/ddlc-themes";
                # MIT covers the generator; the colours themselves are Team Salvato's
                license = pkgs.lib.licenses.mit;
                # Plain config files — nothing here is built for a platform
                platforms = pkgs.lib.platforms.all;
              };
            }
            ''
              mkdir -p $out/share/ddlc-themes
              cp -r ${dist}/. $out/share/ddlc-themes/
            '';

        # The deck theme as the directory a deck points at, so a link to this store path is a
        # theme a slides.md can name
        slidev =
          pkgs.runCommand "slidev-theme-ddlc"
            {
              meta = {
                description = "The Doki Doki Literature Club colours as a Slidev theme";
                homepage = "https://github.com/rokokol/ddlc-themes";
                license = pkgs.lib.licenses.mit;
                platforms = pkgs.lib.platforms.all;
              };
            }
            ''
              cp -r ${dist}/slidev $out
            '';
      });

      # The README's Super Productivity pictures, retaken from the checkout in the current
      # directory: nix run .#sp-demo. The app's web build comes out of the locked package and
      # Playwright with its browsers from the same nixpkgs, so the frames are reproducible.
      # Only Linux, where the package and Chromium are; the package pulls the whole Electron
      # closure, so nothing else in the flake depends on it
      apps =
        nixpkgs.lib.genAttrs
          [
            "x86_64-linux"
            "aarch64-linux"
          ]
          (
            system:
            let
              pkgs = nixpkgs.legacyPackages.${system};
              spWeb = pkgs.runCommand "super-productivity-web" { nativeBuildInputs = [ pkgs.asar ]; } ''
                asar extract ${pkgs.super-productivity}/share/superproductivity/app.asar app
                cp -r app/.tmp/angular-dist/browser $out
              '';
              demo = pkgs.writeShellApplication {
                name = "sp-demo";
                runtimeInputs = [ (pkgs.python3.withPackages (p: [ p.playwright ])) ];
                text = ''
                  export SP_WEB=${spWeb}
                  export PLAYWRIGHT_BROWSERS_PATH=${pkgs.playwright-driver.browsers}
                  export PLAYWRIGHT_SKIP_VALIDATE_HOST_REQUIREMENTS=true
                  exec python3 ${./docs/super-productivity-demo.py} "$@"
                '';
              };
            in
            {
              sp-demo = {
                type = "app";
                program = "${demo}/bin/sp-demo";
                meta.description = "Retake the README's Super Productivity pictures from the checkout";
              };
            }
          );

      # dist/ is committed so a consumer without Nix just copies files; this proves it is what
      # the generator would write today against the palette this flake is locked to
      # For a consumer who reaches for pkgs rather than this flake's packages directly
      overlays.default = final: _prev: {
        ddlc-themes = self.packages.${final.stdenv.hostPlatform.system}.default;
      };

      checks = forAllSystems (pkgs: {
        dist-is-current =
          pkgs.runCommand "dist-is-current"
            {
              nativeBuildInputs = [
                pkgs.jq
                (generatorPython pkgs)
              ];
            }
            ''
              install -m755 ${generator} generate.sh
              cp -r ${srcDir} src
              cp -r ${vendorDir} vendor
              cp -r ${assetsDir} assets
              # generate.sh reads VERSION for the deck theme's manifest
              cp ${versionFile} VERSION
              DDLC_BASE16_LIGHT=${schemes.light} DDLC_BASE16_DARK=${schemes.dark} \
                DDLC_PALETTE_ENV=${palette} DDLC_NERD_DEPARTURE=${nerdDeparture pkgs} \
                DDLC_MYA_NUNITO=${myaNunito pkgs} bash generate.sh >/dev/null
              diff -r ${dist} dist
              touch $out
            '';

        # The club's two outputs come from one profile: the numbers in the Qt Quick file are the
        # stylesheet's custom properties, the ratios that scale the canvas follow from its sizes,
        # the keyframe moments follow from its numbers, the bounce curve is the OutBounce it
        # samples, and the sheet carries all eight frames
        dokis-profile = pkgs.runCommand "dokis-profile" { nativeBuildInputs = [ pkgs.python3 ]; } ''
          python3 ${testsDir}/dokis.py ${dist}/ddlc-dokis.css ${dist}/ddlc-dokis.qml
          touch $out
        '';

        # The club in a browser, which is the only place that answers whether a girl is drawn at
        # all. The sheet and the script are served over loopback, and the check reads the box, the
        # picture on the floor of it, the walk, the hop the pointer asks for, the hold that
        # finishes it after the pointer leaves, the hop a hand-written row gets with no script,
        # and the silence a reader who asks for less motion gets. Firefox and Chromium both, since
        # a sheet can draw in one and collapse in the other. nixpkgs carries the browsers for
        # Linux alone, so that check runs there and this comment is where the gap shows
        dokis-render =
          pkgs.runCommand "dokis-render"
            (
              {
                nativeBuildInputs = nixpkgs.lib.optional pkgs.stdenv.hostPlatform.isLinux (
                  pkgs.python3.withPackages (p: [
                    p.playwright
                    p.pillow
                  ])
                );
              }
              // nixpkgs.lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
                PLAYWRIGHT_BROWSERS_PATH = pkgs.playwright-driver.browsers;
                PLAYWRIGHT_SKIP_VALIDATE_HOST_REQUIREMENTS = "1";
                # A browser in the sandbox has no fontconfig list of its own, and Firefox
                # refuses to start without one; its home is made below, in the build directory
                FONTCONFIG_FILE = "${pkgs.fontconfig}/etc/fonts/fonts.conf";
              }
            )
            ''
              ${nixpkgs.lib.optionalString pkgs.stdenv.hostPlatform.isLinux ''
                export HOME=$PWD/home XDG_CACHE_HOME=$PWD/cache
                mkdir -p "$HOME" "$XDG_CACHE_HOME"
                python3 ${testsDir}/dokis-render.py ${dist}
              ''}
              touch $out
            '';

        # The GIFs show the paper ddlc-roles.json describes: its grid, its period, its colours,
        # and a loop with no seam
        polka-gifs = pkgs.runCommand "polka-gifs" { nativeBuildInputs = [ (generatorPython pkgs) ]; } ''
          python3 ${testsDir}/polka-gifs.py ${dist}
          touch $out
        '';

        # Mya Nunito is Nunito with Greek, arrows and operators from Noto. It must stay variable
        # over Nunito's weights, leave Nunito's own glyphs alone, cover the blocks it is meant
        # for, match Nunito's x-height, grow heavier with the weight without closing the
        # openings between strokes, and space as Nunito's letters do. The openings are measured
        # by src/glyph_openings.py, the generator's own measure
        mya-nunito = pkgs.runCommand "mya-nunito" { nativeBuildInputs = [ (generatorPython pkgs) ]; } ''
          python3 ${testMyaNunito} fonts ${distMyaNunito} ${fontSrc}/vendor ${fontSrc}/src
          touch $out
        '';

        # The report declares Mya Nunito and starts its prose with it, a heading leaves Doki out
        # under data-ddlc-heading="plain" in the kit and the report, and the matplotlib styles
        # name the static family
        mya-nunito-stacks =
          pkgs.runCommand "mya-nunito-stacks" { nativeBuildInputs = [ (generatorPython pkgs) ]; }
            ''
              python3 ${testMyaNunito} stacks ${distFontStacks}
              touch $out
            '';

        # The Super Productivity theme hooks into the app's components, classes and variables,
        # and a rule whose hook the app dropped stops applying in silence. The app's source at
        # the version this lock builds is a small download, where the built app is the whole
        # Electron closure, so the check reads the source
        sp-hooks = pkgs.runCommand "sp-hooks" { nativeBuildInputs = [ pkgs.python3 ]; } ''
          python3 ${testsDir}/sp-hooks.py ${dist}/ddlc-super-productivity.css ${pkgs.super-productivity.src}
          touch $out
        '';

        # Enabling a switch has to be enough: the colours in kitty's config after its own
        # settings, both btop variants deployed and the theme named — and nothing while disabled
        module-wiring =
          let
            wiring = import ./nix/module-test.nix {
              inherit (nixpkgs) lib;
              module = self.homeManagerModules.default;
            };
          in
          pkgs.runCommand "module-wiring"
            {
              nativeBuildInputs = with pkgs; [ jq ];
              dump = builtins.toJSON wiring;
              passAsFile = [ "dump" ];
            }
            ''
              want() { jq -e "$1" "$dumpPath" >/dev/null || { echo "module wiring: $2"; exit 1; }; }

              want '.kitty | test("background #222222")' "the dark colours do not reach kitty"
              want '.kittyLight | test("background #FFFFFF")' "the variant does not reach kitty"
              # kitty takes the last word for a key, so the theme has to land after any setting
              # the consumer wrote next to the module
              want '.kittyOrder | test("#123456[\\s\\S]*#222222")' "the colours do not land last"

              want '.configFiles | index("btop/themes/ddlc-dark.theme")' "the dark theme is not deployed"
              # Both go in whatever the variant is: btop lists its themes directory, so the other
              # one is a keypress away in its own menu
              want '.configFiles | index("btop/themes/ddlc-light.theme")' "the light theme is not deployed"
              want '.btopTheme == "ddlc-dark"' "btop does not name the theme"
              want '.btopThemeLight == "ddlc-light"' "the variant does not reach btop"

              want '.configFiles | index("matplotlib/stylelib/ddlc.mplstyle")' "the light style is not deployed"
              want '.configFiles | index("matplotlib/stylelib/ddlc-dark.mplstyle")' "the dark style is not deployed"
              want '.configFiles | index("matplotlib/ddlc_cmaps.py")' "the colormaps are not deployed"

              # The slug /theme lists is the filename, so the app segment is dropped on the way in
              want '.homeFiles | index(".claude/themes/ddlc-dark.json")' "the dark Claude Code theme is not deployed"
              want '.homeFiles | index(".claude/themes/ddlc-light.json")' "the light Claude Code theme is not deployed"
              # One file for opencode, landing under the name the theme is selected by
              want '.configFiles | index("opencode/themes/ddlc.json")' "the opencode theme is not deployed"

              want '.offKitty == ""' "kitty is themed while disabled"
              want '.offFiles == []' "a theme is deployed while disabled"
              want '.offHomeFiles == []' "a Claude Code theme is deployed while disabled"
              want '.offTheme == null' "btop is themed while disabled"
              touch $out
            '';

        # The one shell file list lives here and nowhere else: CI's shell job is a fast
        # named status for this check, not a second copy of the commands
        scripts-lint =
          pkgs.runCommand "scripts-lint"
            {
              nativeBuildInputs = with pkgs; [
                # check-sh.sh below is moving to reading the script it is given as a tree,
                # out of `shfmt --to-json`, with jq flattening that tree into rows. This
                # sandbox has a scrubbed PATH, so the dev shell's jq is not reachable here
                # and the tool has to be named on this derivation
                jq
                shellcheck
                shfmt
                zsh
              ];
            }
            ''
              files="${generator} ${installer} ${testsDir}/run.sh ${testsDir}/distro.sh ${testsDir}/defects.sh ${checkSh} ${completionsDir}/install.sh.bash"
              # shellcheck disable=SC2086
              shellcheck $files
              # shellcheck disable=SC2086
              shfmt -d -i 2 -ci $files
              # zsh is not shellcheck's language; a parse is what can be checked
              zsh -n ${completionsDir}/install.sh.zsh

              # install.sh, its help and its completions must not drift apart
              mkdir -p repo
              cp ${installer} repo/install.sh
              cp ${versionFile} repo/VERSION
              cp -r ${completionsDir} repo/completions
              cp ${checkSh} repo/check-sh.sh
              (cd repo && bash ./check-sh.sh -c completions/install.sh.bash completions/install.sh.zsh install.sh)
              touch $out
            '';

        # The Nix files themselves: statix's anti-patterns and deadnix's unused bindings, which
        # nix fmt does not look at
        nix-lint =
          pkgs.runCommand "nix-lint"
            {
              nativeBuildInputs = [
                pkgs.statix
                pkgs.deadnix
              ];
            }
            ''
              statix check ${nixFiles}
              deadnix --fail ${nixFiles}
              touch $out
            '';

        # The fast installer suite, in the sandbox: the manifest contract, the
        # per-component sweep, selective uninstall, staging, the refusal path
        install-sh-works =
          pkgs.runCommand "install-sh-works"
            {
              # tests/run.sh builds a deliberately install(1)-less PATH out of these
              nativeBuildInputs = with pkgs; [
                coreutils
                jq
                shfmt
              ];
            }
            ''
              mkdir -p repo/tests
              cp ${installer} repo/install.sh
              cp ${versionFile} repo/VERSION
              cp -r ${dist} repo/dist
              cp -r ${completionsDir} repo/completions
              cp ${checkSh} repo/check-sh.sh
              cp ${testsDir}/run.sh repo/tests/
              chmod +x repo/install.sh repo/tests/*.sh
              patchShebangs repo >/dev/null
              HOME=$PWD bash repo/tests/run.sh "$PWD/repo"
              touch $out
            '';

        # A theme is only usable if every colour reached it, and a missing slot renders as an
        # empty value rather than as an error
        themes-are-filled =
          pkgs.runCommand "themes-are-filled" { nativeBuildInputs = with pkgs; [ jq ]; }
            ''
              for f in ${dist}/ddlc-kitty-*.conf; do
                grep -Eq '^color21 #[0-9A-F]{6}$' "$f" || { echo "$f: the ANSI table is short"; exit 1; }
                if grep -Ev '^(#|$)' "$f" | grep -Ev ' #[0-9A-F]{6}$'; then
                  echo "$f: the value above is not a hex colour" >&2
                  exit 1
                fi
              done
              for f in ${dist}/ddlc-btop-*.theme; do
                grep -q 'theme\[main_bg\]="#' "$f" || { echo "$f: no background"; exit 1; }
                # Only the mid and end of a scaleless meter are deliberately empty
                if grep -Ev '^(#|$)' "$f" | grep -Ev '^theme\[[a-z_]+\]="(#[0-9A-F]{6})?"$'; then
                  echo "$f: the line above is not a theme[key]=\"#hex\"" >&2
                  exit 1
                fi
              done
              # matplotlib takes its hex bare, so every colour-carrying rcparam must end in six hex
              # digits — except the cycler, which is a list of them
              for f in ${dist}/ddlc.mplstyle ${dist}/ddlc-dark.mplstyle; do
                grep -Eq "^axes.prop_cycle:  cycler\('color', \['[0-9A-F]{6}'" "$f" \
                  || { echo "$f: no cycler"; exit 1; }
                if grep -E 'colou?r:' "$f" | grep -Ev '(color:( +[0-9A-F]{6}| +cycler.*)|labelcolor: +[0-9A-F]{6})$'; then
                  echo "$f: the value above is not a bare hex colour" >&2
                  exit 1
                fi
              done
              # A letter reads literal colours only: every colour is a hex, every style is filled
              # and carries no var(), which Gmail would drop
              jq -e '(.colors | length > 0)
                and ([.colors[] | select(test("^#[0-9A-F]{6}$") | not)] == [])
                and (.styles | length > 0)
                and ([.styles[] | select(test("[{}]|var\\(")) ] == [])' \
                ${dist}/ddlc-mail.json >/dev/null \
                || { echo "ddlc-mail.json: a colour is not a hex or a style is not literal"; exit 1; }
              # The syntax table names the same roles in both variants, each a hex
              jq -e '(.dark | keys) == (.light | keys) and (.dark | length > 0)
                and ([.dark[], .light[] | select(test("^#[0-9A-F]{6}$") | not)] == [])' \
                ${dist}/ddlc-syntax.json >/dev/null \
                || { echo "ddlc-syntax.json: the variants differ or a colour is not a hex"; exit 1; }
              # The roles name the same set in both variants, each a hex with an optional alpha,
              # and the paper has a grid in whole pixels and a drift period in seconds
              jq -e '(.dark | keys) == (.light | keys) and (.dark | length > 0)
                and ([.dark[], .light[] | select(test("^#[0-9A-F]{6}([0-9A-F]{2})?$") | not)] == [])
                and (.polka.tile | type == "number" and . > 0)
                and (.polka.dot | type == "number" and . > 0)
                and (.polka.period | type == "number" and . > 0)' \
                ${dist}/ddlc-roles.json >/dev/null \
                || { echo "ddlc-roles.json: the variants differ, a colour is not a hex or the grid is unset"; exit 1; }
              for f in ${dist}/ddlc-claude-code-*.json; do
                jq -e '(.overrides | length) > 0
                  and ([.overrides[] | select(test("^#[0-9A-F]{6}$") | not)] == [])' "$f" >/dev/null \
                  || { echo "$f: an override is not a hex colour"; exit 1; }
              done
              # Every def is a hex and every theme value resolves: a def by name, "none", or the
              # hex generate.sh mixes out of a def
              jq -e '. as $r
                | (.defs | length > 0)
                and ([.defs[] | select(test("^#[0-9A-F]{6}$") | not)] == [])
                and ([.theme[] | if type == "object" then .dark, .light else . end
                      | . as $v | select(($v == "none" or ($r.defs | has($v))
                        or test("^#[0-9A-F]{6}$")) | not)] == [])' \
                ${dist}/ddlc-opencode.json >/dev/null \
                || { echo "ddlc-opencode.json: a value does not resolve against defs"; exit 1; }
              # Super Productivity warns about a theme that leaves a token of its contract unset,
              # in either variant, and refuses one that loads anything
              sp=${dist}/ddlc-super-productivity.css
              for block in 'body {' 'body.isDarkTheme {'; do
                for token in surface-0 surface-1 surface-2 surface-3 surface-4 ink-strong ink \
                  ink-muted ink-on-channel separator divider scrim; do
                  awk -v b="$block" -v t="  --$token: " '
                    $0 == b { on = 1; next }
                    on && /^}/ { on = 0 }
                    on && index($0, t) == 1 { found = 1 }
                    END { exit !found }' "$sp" || { echo "$sp: $block sets no --$token"; exit 1; }
                done
              done
              # A channel token is three numbers that rgba() takes apart, not a colour
              if grep -E '^  --(ink-on-channel|[a-z0-9-]+-no-rgb): ' "$sp" | grep -Ev ': [0-9]{1,3}, [0-9]{1,3}, [0-9]{1,3};$'; then
                echo "$sp: the channel token above is not three numbers" >&2
                exit 1
              fi
              if grep -nE '@import|url\(|image\(|image-set\(' "$sp"; then
                echo "$sp: Super Productivity refuses a theme that loads anything" >&2
                exit 1
              fi
              touch $out
            '';

        # A deck theme is usable when a deck can point at it: the manifest names the package,
        # the stylesheet carries the roles and the paper, the Shiki theme colours every scope
        # with a hex, and the faces a deck draws with travel beside it
        slidev-theme = pkgs.runCommand "slidev-theme" { nativeBuildInputs = with pkgs; [ jq ]; } ''
          jq -e '.name == "slidev-theme-ddlc"
            and (.version | test("^[0-9]"))
            and .slidev.colorSchema
            and (.files | length > 0)' \
            ${dist}/slidev/package.json >/dev/null \
            || { echo "package.json does not describe a Slidev theme"; exit 1; }
          css=${dist}/slidev/styles/index.css
          for role in ground text dots accent line kind-note font-prose font-data; do
            grep -q -- "--ddlc-$role:" "$css" || { echo "$css: no --ddlc-$role"; exit 1; }
          done
          grep -q 'radial-gradient' "$css" || { echo "$css: the paper draws no dots"; exit 1; }
          jq -e '(.tokenColors | length > 0)
            and ([.tokenColors[] | select((.scope | length) == 0
              or (.settings.foreground | test("^#[0-9A-F]{6}$") | not))] == [])' \
            ${dist}/slidev/syntax/ddlc.json >/dev/null \
            || { echo "ddlc.json: a scope has no hex colour"; exit 1; }
          for asset in setup/shiki.ts layouts/links.vue global-bottom.vue \
            vendor/fonts/MyaNunito.woff2 vendor/fonts/MyaNunito-Italic.woff2 \
            vendor/fonts/DepartureMono-Regular.woff2; do
            [ -s "${dist}/slidev/$asset" ] || { echo "$asset is missing from the theme"; exit 1; }
          done
          touch $out
        '';
      });

      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          packages = [
            pkgs.shellcheck
            pkgs.shfmt
            pkgs.jq
            pkgs.statix
            pkgs.deadnix
            (generatorPython pkgs)
          ];
          # So generate.sh runs with no arguments inside the shell
          DDLC_BASE16_LIGHT = schemes.light;
          DDLC_BASE16_DARK = schemes.dark;
          DDLC_PALETTE_ENV = palette;
          DDLC_NERD_DEPARTURE = nerdDeparture pkgs;
        };
      });

      formatter = forAllSystems (pkgs: pkgs.nixfmt-tree);
    };
}
