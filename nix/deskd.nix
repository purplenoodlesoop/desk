# The backend (deskd/), in Kelp.
{
  pkgs,
  lib,
  inputs,
  protoSrc,
  protoFiles,
  ...
}:
let
  inherit (inputs) kelp;
  inherit (pkgs.stdenv.hostPlatform) system;
  tools = kelp.packages.${system};
  inherit (kelp.inputs.nixpkgs.legacyPackages.${system}) protobuf;

  project = kelp.lib.project {
    src = ../deskd;
    main = {
      deskd = "Main";
      desk-shells = "DeskShells";
      claude-trial = "ClaudeTrial";
      stories = "Stories";
    };
    systems = [ system ];
    testFiles = {
      inherit recorded;
      stories = "${programs.stories}/bin/stories";
      turns = ../deskd/Stories;
      # A build on Linux has no programs but its shell.
      tools = "${pkgs.coreutils}/bin";
    };
  };

  programs = project.packages.${system};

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

  # A deskd that runs sees by where lib/deskd leads that another one is
  # installed, and by what is in there which of the held programs that one takes
  # up. It starts the desk-shells beside it.
  packageWith =
    marks:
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
        cp ${programs.deskd}/bin/deskd ${programs.desk-shells}/bin/desk-shells $out/bin/
      '';

  package = packageWith [
    "sessions"
    "agents"
  ];

  # For the story of an update: the same twice more, elsewhere, and one from
  # before agents were held.
  updates = [
    package
    (package.overrideAttrs { name = "deskd-second"; })
    (package.overrideAttrs { name = "deskd-third"; })
    (packageWith [ "sessions" ])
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
  lived = story: livedWith (packagesOf story) story;

  livedWith =
    packages: story:
    pkgs.runCommand "deskd-story-${story}"
      {
        # Servers on the sockets of a folder of its own.
        __darwinAllowLocalNetworking = true;
        STORY_PATH = lib.makeBinPath storyTools;
      }
      ''
        export TMPDIR=$(mktemp -d /tmp/story.XXXXXX) PATH=$PATH:$STORY_PATH
        trap 'rm -rf "$TMPDIR"' EXIT
        ${programs.stories}/bin/stories live ${../deskd/Stories}/${story}.story ${../deskd/Stories} ${packages} > told
        diff -u ${../deskd/Stories}/${story}.story told || {
          echo "deskd tells it otherwise. When that is right: nix run .#deskd-stories -- ${story}"
          exit 1
        }
        touch $out
      '';

  storyChecks =
    lib.mapAttrs' (story: lib.nameValuePair "story-${story}") (lib.genAttrs stories lived)
    // lib.mapAttrs' (
      rev: before: lib.nameValuePair "story-older-${rev}" (livedWith "${before} ${package}" "older")
    ) older;

  # Stories mostly wait, and Nix lives only as many at once as there are processors.
  isLong =
    name:
    lib.any (story: lib.hasPrefix "story-${story}" name) [
      "agents"
      "older"
      "day"
      "lives"
    ];

  # Desk/V1, as protoc-gen-kelp writes them from the contract.
  messages =
    pkgs.runCommandLocal "deskd-messages"
      {
        nativeBuildInputs = [
          protobuf
          tools.kelp
          tools.protoc-gen-kelp
        ];
      }
      ''
        mkdir "$out"
        protoc -I ${protoSrc} -I ${protobuf}/include --kelp_out="$out" \
          --kelp_opt=types=${../deskd/desk.types} \
          ${protoFiles}
        kelp fmt "$out"
      '';
in
{
  flake.packages.deskd = package;

  ci.parts = {
    stories = lib.filter (name: !isLong name) (lib.attrNames storyChecks);
    stories-long = lib.filter isLong (lib.attrNames storyChecks);
  };

  # nix build .#check, .#test.<Module> and .#doc, as in every project of Kelp.
  flake.output.legacyPackages = project.legacyPackages.${system};

  flake.output.checks =
    lib.mapAttrs' (name: lib.nameValuePair "deskd-${name}") project.checks.${system}
    // storyChecks
    // {
      deskd-messages = pkgs.runCommandLocal "deskd-messages-check" { } ''
        diff -ru ${../deskd/Desk} ${messages}/Desk || {
          echo "the contract changed: nix run .#deskd-messages"
          exit 1
        }
        touch "$out"
      '';

    };

  tasks = {
    deskd-dev = {
      description = "Run the deskd of the working tree (DESK_HOME defaults to .desk-dev)";
      body = ''
        set -euo pipefail
        export DESK_HOME="''${DESK_HOME:-$(git rev-parse --show-toplevel)/.desk-dev}"
        exec ${package}/bin/deskd
      '';
    };

    deskd-messages = {
      description = "Write deskd/Desk/ from the contract";
      body = ''
        cd "$(git rev-parse --show-toplevel)/deskd"
        rm -rf Desk
        cp -R ${messages}/. .
        chmod -R u+w Desk
      '';
    };

    deskd-stories = {
      description = "Live the stories of deskd/Stories once more, or only those named, and write what is told into them";
      body = ''
        set -euo pipefail
        export PATH=$PATH:${lib.makeBinPath storyTools}
        cd "$(git rev-parse --show-toplevel)/deskd/Stories"
        if [ $# = 0 ]; then set -- ${lib.concatStringsSep " " stories}; fi
        folder=$(mktemp -d /tmp/story.XXXXXX)
        trap 'rm -rf "$folder"' EXIT
        lives() {
          mkdir "$folder/$1"
          packages="${lib.concatStringsSep " " updates}"
          if [ "$1" = older ]; then packages="${packagesOf "older"}"; fi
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

    app-smoke = {
      description = "Run the app against a deskd of its own with a stand-in for Claude Code, as somebody who uses it";
      body = ''
        set -euo pipefail
        root=$(git rev-parse --show-toplevel)
        folder=$(mktemp -d /tmp/app-smoke.XXXXXX)
        mkfifo "$folder/held"
        ${programs.stories}/bin/stories stage "$folder" ${../deskd/Stories} ${package} \
          < "$folder/held" 2> "$folder/log" &
        stage=$!
        # The stage stands as long as this end is open.
        exec 9> "$folder/held"
        trap 'exec 9>&-; wait $stage || true; rm -rf "$folder"' EXIT
        "$root/app/tool/smoke/run.sh" "$folder"
      '';
    };

    claude-trial = {
      description = "Try the exchange with the real Claude Code, once, and say what is otherwise than deskd takes it to be";
      body = ''
        set -eu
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

    deskd-deps = {
      description = "Bring deskd's go.mod, go.sum and vendor.hash up to date with its imports";
      body = ''
        cd "$(git rev-parse --show-toplevel)/deskd"
        ${project.apps.${system}.deps.program}
      '';
    };
  };
}
