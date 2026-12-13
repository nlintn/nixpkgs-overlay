lib:

{
  attrsToListRecursive =
    attrs:
    let
      concatNames = n: lib.map ({ name, value }: lib.nameValuePair ([ n ] ++ name) value);
      aux =
        attrs:
        lib.flatten (
          lib.mapAttrsToList (
            n: v:
            if lib.isAttrs v && !lib.isDerivation v then concatNames n (aux v) else lib.nameValuePair [ n ] v
          ) attrs
        );
    in
    aux attrs;

  mkSetPrefixOpts = args: {
    options = lib.mergeAttrsList (
      lib.mapAttrsToListRecursive (
        fullPath: values:
        let
          path = lib.dropEnd 1 fullPath;
          prefix = lib.head (lib.takeEnd 1 fullPath);
        in
        lib.setAttrByPath path (
          lib.mkOption {
            type = lib.types.attrsOf (
              lib.types.submodule (
                { name, ... }:
                lib.mergeAttrsList (
                  lib.map (lib.mapAttrs (_: v: lib.mkIf (lib.hasPrefix prefix name) (lib.mkForce v))) values
                )
              )
            );
          }
        )
      ) args
    );
  };

  eachSystem = lib.genAttrs lib.systems.flakeExposed;
  eachSystemPkgs' =
    nixpkgs: config: overlays: f:
    lib.mapAttrs (_: f) (lib.eachSystem (system: import nixpkgs { inherit system config overlays; }));
  eachSystemPkgs = nixpkgs: lib.eachSystemPkgs' nixpkgs { } [ ];

  recursiveExtend =
    let
      f =
        base: override:
        lib.mapAttrs (n: v: base.${n}.extend or (lib.const v) (final: prev: f prev v)) override;
    in
    f;

  safeGetExe = x: lib.escapeShellArg (lib.getExe x);
  safeGetExe' = x: name: lib.escapeShellArg (lib.getExe' x name);
}
