# The backend (deskd/), in Kelp.
{
  kelp,
  check,
  task,
  parts,
  inputs,
  pkgs,
  lib,
  system,
  ...
}:
let
  inherit (parts.backend) programs;

  # What the backend in TypeScript and the Agent SDK did in the same case. The
  # databases are kept as text, and what only has to be long by a word.
  recorded = pkgs.runCommandLocal "deskd-recorded" { nativeBuildInputs = [ pkgs.sqlite ]; } ''
    cp -r ${../deskd/recorded} $out
    chmod -R u+w $out
    long=$(printf 'é%.0s' $(seq 50000))
    for each in $out/claude/projects/-/*.jsonl; do
      text=$(< "$each")
      printf '%s\n' "''${text//<long>/$long}" > "$each"
    done
    for each in $out/*.sql; do
      sqlite3 "''${each%.sql}.sqlite" < "$each"
    done
  '';

  # A deskd that runs sees by where lib/deskd leads, and by the build in there,
  # that another one is installed, and by what else is in there which of the held
  # programs that one takes up. It starts the desk-shells beside it.
  packageWith =
    marks: build:
    pkgs.runCommandLocal "deskd"
      {
        meta = {
          description = "The desk backend: Claude sessions and shells behind one gRPC socket";
          mainProgram = "deskd";
          platforms = lib.platforms.darwin ++ lib.platforms.linux;
        };
      }
      ''
        mkdir -p $out/bin $out/lib/deskd
        touch ${lib.concatMapStringsSep " " (mark: "$out/lib/deskd/${mark}") marks}
        ${lib.optionalString (build != null) "echo ${toString build} > $out/lib/deskd/build"}
        cp ${programs.deskd}/bin/deskd ${programs.desk-shells}/bin/desk-shells $out/bin/
      '';

  holding = packageWith [
    "sessions"
    "agents"
  ];
  package = holding null;

  # On a Mac a deskd also comes with the app, and the newer one runs, by the
  # time of its commit. Elsewhere the host alone says which one runs, and what
  # is the same after a commit stays the same package.
  dated =
    if pkgs.stdenv.hostPlatform.isDarwin then holding (inputs.self.lastModified or 0) else package;

  # For the story of an update: the same twice more, elsewhere, and one from
  # before agents were held.
  updates = [
    package
    (package.overrideAttrs { name = "deskd-second"; })
    (package.overrideAttrs { name = "deskd-third"; })
    (packageWith [ "sessions" ] null)
  ];

  # A deskd that can be installed, and then does this instead of running.
  broken =
    build: does:
    (holding build).overrideAttrs (before: {
      buildCommand = before.buildCommand + ''
        rm -f $out/bin/deskd
        cat > $out/bin/deskd <<'end'
        #!${pkgs.runtimeShell}
        if [ "$1" = install ]; then exec ${package}/bin/deskd install @out@; fi
        ${does}
        end
        substituteInPlace $out/bin/deskd --replace-fail @out@ "$out"
        chmod +x $out/bin/deskd
      '';
    });

  # For the story of a deskd that somebody brings: the host's own, from before
  # builds were told, and then each that is brought.
  brought = [
    package
    (holding 200)
    (holding 100)
    (broken 300 "exit 1")
    (broken 300 "exit 1")
    (broken 400 ''exec -a "$0" sleep 100000'')
    (holding 500)
  ];

  stories = map (lib.removeSuffix ".story") (
    lib.filter (lib.hasSuffix ".story") (lib.attrNames (builtins.readDir ../deskd/Stories))
  );

  # Versions that ran where work was done, for the story `older`: what they left
  # there is taken up by this one. Built by their own flakes, and only for it.
  older = lib.genAttrs [
    "27c0b9aa51f0251c594895ddf02f7ccf60b4d98e"
    "91731503afab7c8df5ea09327d88b8c93bed22f3"
  ] (rev: (builtins.getFlake "github:purplenoodlesoop/desk/${rev}").packages.${system}.deskd);

  packagesOf =
    story:
    lib.concatStringsSep " " (
      if story == "older" then
        [
          (lib.head (lib.attrValues older))
          package
        ]
      else if story == "bring" then
        brought
      else
        updates
    );

  # What a story needs beside its stand-ins. A build on a Mac cannot ask `ps`
  # who has something to do.
  storyTools = [
    pkgs.coreutils
    pkgs.procps
  ]
  ++ lib.optional pkgs.stdenv.hostPlatform.isDarwin (
    pkgs.runCommandCC "awake" { } ''
      mkdir -p $out/bin
      $CC -O2 -Wall -Werror -o $out/bin/awake ${./awake.c}
    ''
  );

  # A story of deskd/Stories, lived once more, has to be told as it is written.
  lived =
    packages: story:
    check {
      tools = storyTools;
      # Stories mostly wait, and Nix lives only as many at once as there are processors.
      job = if lib.elem story long then "stories-long" else "stories";
      # Servers on the sockets of a folder of its own.
      run = ''
        # The stage gives it to the deskd that it starts.
        export STORY_PATH=${lib.makeBinPath storyTools}
        export TMPDIR=$(mktemp -d /tmp/story.XXXXXX)
        trap 'rm -rf "$TMPDIR"' EXIT
        ${programs.stories}/bin/stories live ${../deskd/Stories}/${story}.story ${../deskd/Stories} ${packages} > told
        diff -u ${../deskd/Stories}/${story}.story told || {
          echo "deskd tells it otherwise. When that is right: nix run .#deskd-stories -- ${story}"
          exit 1
        }
      '';
    };

  long = [
    "agents"
    "older"
    "day"
    "lives"
  ];
in
{
  deskd = dated;

  backend = kelp {
    src = ../deskd;
    main = {
      deskd = "Main";
      desk-shells = "DeskShells";
      claude-trial = "ClaudeTrial";
      stories = "Stories";
    };
    messages = parts.contract;
    types = ../deskd/desk.types;
    testFiles = {
      inherit recorded;
      stories = "${programs.stories}/bin/stories";
      turns = ../deskd/Stories;
      # A build on Linux has no programs but its shell.
      tools = "${pkgs.coreutils}/bin";
    };
  };

  deskd-dev = task {
    about = "Run the deskd of the working tree (DESK_HOME defaults to .desk-dev)";
    run = ''
      export DESK_HOME="''${DESK_HOME:-$PWD/.desk-dev}"
      cd "$OLDPWD"
      exec ${package}/bin/deskd
    '';
  };

  deskd-stories = task {
    about = "Live the stories of deskd/Stories once more, or only those named, and write what is told into them";
    tools = storyTools ++ [ pkgs.git ];
    run = ''
      cd deskd/Stories
      if [ $# = 0 ]; then set -- ${lib.concatStringsSep " " stories}; fi
      folder=$(mktemp -d /tmp/story.XXXXXX)
      trap 'rm -rf "$folder"' EXIT
      lives() {
        mkdir "$folder/$1"
        packages="${lib.concatStringsSep " " updates}"
        if [ "$1" = older ]; then packages="${packagesOf "older"}"; fi
        if [ "$1" = bring ]; then packages="${packagesOf "bring"}"; fi
        # shellcheck disable=SC2086
        TMPDIR="$folder/$1" ${programs.stories}/bin/stories live "$1.story" . $packages > "$folder/$1.told" 2> "$folder/$1.log" || {
          cat "$folder/$1.log" >&2
          return 1
        }
        cp "$folder/$1.told" "$1.story"
      }
      all=()
      for story in "$@"; do
        lives "$story" &
        all+=($!)
      done
      for each in "''${all[@]}"; do wait "$each"; done
      git diff --stat .
    '';
  };

  app-smoke = task {
    about = "Run the app against a deskd of its own with a stand-in for Claude Code, as somebody who uses it";
    run = ''
      folder=$(mktemp -d /tmp/app-smoke.XXXXXX)
      mkfifo "$folder/held"
      ${programs.stories}/bin/stories stage "$folder" ${../deskd/Stories} ${package} \
        < "$folder/held" 2> "$folder/log" &
      stage=$!
      # The stage stands as long as this end is open.
      exec 9> "$folder/held"
      trap 'exec 9>&-; wait $stage || true; rm -rf "$folder"' EXIT
      app/tool/smoke/run.sh "$folder"
    '';
  };

  claude-trial = task {
    about = "Try the exchange with the real Claude Code, once, and say what is otherwise than deskd takes it to be";
    run = ''
      claude=$(command -v claude)
      folder=$(mktemp -d /tmp/claude-trial.XXXXXX)
      mkdir "$folder/home" "$folder/project"
      DESK_HOME="$folder/home" ${programs.desk-shells}/bin/desk-shells sessions &
      holder=$!
      trap 'kill $holder; wait $holder || true; rm -rf "$folder"' EXIT
      sleep 1
      trial=${programs.claude-trial}/bin/claude-trial
      "$trial" ask "$claude" "$folder" "Run exactly this with the Bash tool, nothing else: touch made.txt"
      "$trial" answer "$claude" "$folder"
      [ -z "$(ls "$folder/project")" ] || echo "WRONG  a denied tool has run"
    '';
  };
}
// lib.mapAttrs' (story: lib.nameValuePair "story-${story}") (
  lib.genAttrs stories (story: lived (packagesOf story) story)
)
// lib.mapAttrs' (
  rev: before: lib.nameValuePair "story-older-${rev}" (lived "${before} ${package}" "older")
) older
