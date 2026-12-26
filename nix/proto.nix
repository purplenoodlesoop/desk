{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  inherit (lib.fileset) toSource unions;

  protoSrc = toSource {
    root = ../proto;
    fileset = ../proto;
  };

  # Written out rather than globbed: globbing a store path would drag in
  # import-from-derivation.
  protoFiles = lib.concatStringsSep " " [
    "desk/v1/claude.proto"
    "desk/v1/events.proto"
    "desk/v1/holder.proto"
    "desk/v1/layout.proto"
    "desk/v1/shell.proto"
    "desk/v1/status.proto"
    "desk/v1/tabs.proto"
    "desk/v1/workspace.proto"
  ];

  proto-dart =
    pkgs.runCommand "desk-proto-dart"
      {
        nativeBuildInputs = [
          pkgs.protobuf
          inputs.protoc-gen-dart-adt.packages.${pkgs.stdenv.hostPlatform.system}.default
        ];
      }
      ''
        mkdir -p "$out"
        protoc \
          --plugin=protoc-gen-dart=${
            inputs.protoc-gen-dart-adt.packages.${pkgs.stdenv.hostPlatform.system}.default
          }/bin/protoc-gen-dart \
          --dart_out=grpc:"$out" \
          -I ${protoSrc} -I ${pkgs.protobuf}/include \
          ${protoFiles} google/protobuf/timestamp.proto
      '';

  bufSource = toSource {
    root = ../.;
    fileset = unions [
      ../buf.yaml
      ../proto
    ];
  };
in
{
  flake.packages = { inherit proto-dart; };

  flake.output.checks.proto =
    pkgs.runCommand "desk-proto-check" { nativeBuildInputs = [ pkgs.buf ]; }
      ''
        cd ${bufSource}
        export HOME=$TMPDIR
        buf lint
        buf format --diff --exit-code
        touch $out
      '';

  _module.args.protoSrc = protoSrc;
  _module.args.protoFiles = protoFiles;
}
