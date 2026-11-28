# Arquitectura de Desarrollo Limpio en Arch Linux
**Stack:** Nix (Flakes + direnv) + Podman (Rootless) + Distrobox

Este documento resume la configuración, arquitectura y comandos esenciales para mantener el sistema operativo base (**Arch Linux**) completamente limpio, ligero y libre de conflictos de dependencias.

---

## Arquitectura General

| Herramienta | Propósito | Nivel de Aislamiento |
| :--- | :--- | :--- |
| **Nix + direnv** | Lenguajes, compiladores y herramientas CLI por proyecto (Node, Python, Rust, etc.). | Aislado por directorio (`/nix/store`), corriendo de forma nativa en la CPU. |
| **Podman** | Servicios de infraestructura y bases de datos (PostgreSQL, Redis, Nginx). | Contenedores *rootless* (sin demonio en segundo plano ni permisos de `root`). |
| **Distrobox** | Entornos completos de otras distribuciones Linux (Ubuntu, Kali Linux). | Contenedores integrados que comparten `/home`, red, GPU y sonido del host. |

---

## 1. Nix + Flakes + direnv
Permite cargar versiones exactas de herramientas de programación automáticamente al entrar a la carpeta de un proyecto y descargarlas al salir.

### Archivos base en cada proyecto
1. **`flake.nix`** (Define las herramientas exactas del proyecto):
   ```nix
   {
     description = "Entorno de desarrollo aislado";
     inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

     outputs = { self, nixpkgs }:
       let
         system = "x86_64-linux";
         pkgs = nixpkgs.legacyPackages.\${system};
       in {
         devShells.\${system}.default = pkgs.mkShell {
           packages = with pkgs; [
             nodejs_22
             python312
             ripgrep
           ];
           shellHook = ''
             echo "Entorno cargado: Node \((node -v) \vert{}\)(python -V)"
           '';
         };
       };
   }
   ```
2. **`.envrc`** (Conecta `direnv` con el Flake):
   ```bash
   use flake
   ```

### Comandos esenciales de Nix
* **Autorizar un proyecto nuevo:** `direnv allow`
* **Probar un paquete temporalmente sin instalarlo:** `nix-shell -p <paquete>`
* **Buscar el nombre exacto de un paquete:** `nix search nixpkgs <nombre>`
* **Actualizar versiones en el `flake.lock`:** `nix flake update`
* **Limpiar paquetes antiguos no utilizados (liberar espacio):** `nix-collect-garbage -d`
* **Nota de Git:** Si inicializas Git en un proyecto, debes hacer `git add flake.nix flake.lock` para que Nix pueda leerlos.

---

## 2. Podman (Contenedores Rootless)
Reemplazo directo de Docker que no requiere un demonio corriendo como `root`, ahorrando batería y memoria RAM.

### Ejemplo de `compose.yml`
```yaml
services:
  db:
    image: postgres:16-alpine
    container_name: proyecto-postgres
    restart: unless-stopped
    environment:
      POSTGRES_USER: abdiel
      POSTGRES_PASSWORD: password123
      POSTGRES_DB: mi_app_dev
    ports:
      - "5432:5432"
    volumes:
      - postgres_data:/var/lib/postgresql/data

  cache:
    image: redis:7-alpine
    container_name: proyecto-redis
    restart: unless-stopped
    ports:
      - "6379:6379"

volumes:
  postgres_data:
```

### Comandos esenciales de Podman
* **Levantar servicios en segundo plano:** `podman-compose up -d`
* **Ver contenedores activos (usuario normal):** `podman ps -a`
* **Ver contenedores activos (privilegiados / root):** `sudo podman ps -a`
* **Entrar a la consola de PostgreSQL:** `podman exec -it proyecto-postgres psql -U abdiel -d mi_app_dev`
* **Entrar a la terminal interna de un contenedor:** `podman exec -it <nombre_o_id> sh`
* **Apagar servicios (conservando volúmenes de datos):** `podman-compose down`
* **Apagar servicios y borrar datos:** `podman-compose down -v`

---

## 3. Distrobox
Permite correr distribuciones completas encima de Podman integradas con tu carpeta `/home` y tu entorno gráfico de Arch.

### Comandos esenciales de Distrobox
* **Crear contenedor normal (ej. Ubuntu):**
  `distrobox create --name ubuntu-dev --image ubuntu:24.04`
* **Crear contenedor con permisos de red avanzados (ej. Kali Linux):**
  `distrobox create --root --name kali --image docker.io/kalilinux/kali-rolling`
* **Entrar a un contenedor:**
  `distrobox enter ubuntu-dev` *(o agregar `--root` para Kali)*
* **Exportar un programa CLI al host (ejecutar desde dentro del contenedor):**
  `distrobox-export --bin /usr/bin/<programa> --export-path ~/.local/bin`
* **Exportar una app gráfica al menú de Arch (ejecutar desde dentro del contenedor):**
  `distrobox-export --app <nombre_app>`
* **Eliminar una app exportada:**
  `distrobox-export --app <nombre_app> --delete`
* **Listar contenedores creados:** `distrobox list` (y `distrobox list --root` para los privilegiados)
* **Detener un contenedor para liberar RAM:** `distrobox stop <nombre>`
* **Eliminar un contenedor por completo:** `distrobox rm <nombre>`

---

## Reglas de Mantenimiento y Buenas Prácticas
1. **Regla de oro:** Nunca instales librerías de desarrollo con `sudo pacman -S` ni `pip/npm -g`. Usa siempre `flake.nix`.
2. **Configuración de Fish (`~/.config/fish/config.fish`):** Como Distrobox comparte tu `/home`, envuelve los comandos exclusivos de Arch en condicionales para evitar errores al entrar a Ubuntu/Kali:
   ```fish
   if type -q direnv
       direnv hook fish | source
   end
   ```
3. **Puertos en Podman:** Al correr sin `root`, usa siempre puertos mayores a `1024` (ej. `8080:80` en lugar de `80:80`).

<img width="1366" height="768" alt="Captura desde 2026-11-28 14-17-22" src="https://github.com/user-attachments/assets/10900cdc-78bc-4376-a30e-4446e87aaf39" />

