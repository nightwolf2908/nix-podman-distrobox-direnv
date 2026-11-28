{
  description = "Entorno de desarrollo aislado";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs = { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
    in
    {
      devShells.${system}.default = pkgs.mkShell {
        packages = with pkgs; [
          nodejs_22
          python312
          ripgrep
        ];

        # Variables de entorno o comandos que quieras correr al entrar
        shellHook = ''
          echo "Entorno Flake cargado (Node $(node -v) | $(python -V))"
        '';
      };
    };
}
