# hydra-builder with its build log batched into larger messages. Each small piece of zstd output was its own gRPC
# message and HTTP/2 DATA frame. PureDarwin builds log so much that h2 0.4.20 closed the whole connection to the
# queue runner (GOAWAY too_many_data_frames, ENHANCE_YOUR_CALM), and the builder then aborted every running build.
# Hydra upstream (master as of 2026-12-14) still sends one message per piece, so this is a local patch.
{ pkgs, ... }:

{
  services.hydra-builder.package = pkgs.hydra-builder.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ./hydra-builder-batch-logs.patch ];
  });
}
