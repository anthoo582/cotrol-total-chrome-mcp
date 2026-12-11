# Automa — control total de Chrome

Capa de automatización sobre `chrome-devtools-mcp` (la copia offline de este repo).
Es un **control total de tu Chrome**: el agente maneja tu navegador real, con tu
sesión y tus logins, para que le pidas cosas como "abrí esto", "completá el
formulario", "subí este video a Instagram y a TikTok", o "testeá mi web".

No modifica el paquete MCP. Agrega skills, plantillas y scripts por encima.

```

automa/
  skills/
    control-chrome/      Control general: pestañas, navegar, clic, teclado, archivos, capturas, consola, red
    publicador-redes/    Cómo publicar en IG, FB, X, TikTok, LinkedIn, YouTube, Threads, Reddit, Pinterest
    testing-web/         Cómo hacer QA: formularios, consola, red, responsive, accesibilidad, performance
  plantillas/
    brief-publicacion.json    Una pieza (qué se publica y dónde)
    cola-publicaciones.json   Varias piezas para revisar antes de publicar
    reporte-test.md           Formato de reporte de QA
  scripts/
    iniciar-chrome.ps1   Abre Chrome depurable (perfil real o aislado)
    test-web.ps1         Smoke test de una URL con el CLI
    instalar-skills.ps1  Copia las skills a ~/.claude/skills
```

## Requisitos

- Windows, PowerShell 5.1+.
- Node.js (probado con v24) y npm.
- Google Chrome 144 o superior (para `--autoConnect`).
- Claude Code con el MCP `chrome-devtools` habilitado (ver `../LEEME.txt`).

## 1. Conectar el MCP a tu Chrome

Esto es lo único que hay que hacer para que el agente "agarre" tu sesión: mientras
el MCP esté conectado a tu Chrome, ya está logueado en todo lo que vos estás.

Hay dos caminos. Elegí uno.

### A) `--autoConnect` (recomendado: usa tu Chrome y tus sesiones)

1. Abrí Chrome.
2. Entrá a `chrome://inspect/#remote-debugging` y activá la depuración remota.
3. En tu config MCP: `--autoConnect` (ya está en `../config_claude_json.json`).
4. Reconectá con `/mcp`.

Chrome tiene que estar **visible** (no headless) para publicar en redes.

### B) Navegador depurable con puerto (perfil aislado, sin tocar el tuyo)

```powershell
.\automa\scripts\iniciar-chrome.ps1 -Modo aislado
```

Se abre Chrome con un perfil en `.chrome-automa` y el puerto `9222`. Iniciá sesión
una vez en cada red; queda guardado en ese perfil. En la config MCP usá:

```json
"args": ["/c","npx","-y","chrome-devtools-mcp@latest","--browserUrl","http://127.0.0.1:9222"]
```

Para usar tu perfil real con puerto: cerrá todas las ventanas de Chrome y corré
`.\automa\scripts\iniciar-chrome.ps1 -Modo real`.

## 2. Instalar las skills

```powershell
.\automa\scripts\instalar-skills.ps1
```

Copia `control-chrome`, `publicador-redes` y `testing-web` a `~/.claude/skills`.
Reiniciá la sesión. Después el agente las carga solo cuando haga falta.

## 3. Subir un video a redes (lo que pediste)

Con el MCP conectado, pedile directo:

> "Subí `C:\Users\aelopez\Desktop\video.mp4` a mi Instagram y a TikTok.
> Texto: 'Nuevo video'. Público."

El agente:
1. Verifica que el archivo exista y sea apto (MP4/MOV; vertical para Reels/TikTok).
2. Detecta que ya estás logueado (usa tu sesión, no pide contraseña).
3. Abre el compositor de cada red, sube el video con `upload_file`.
4. Espera el procesamiento y completa texto/opciones.
5. Te muestra el borrador y **pide confirmación** antes de publicar.
6. Publica y deja captura de comprobante.

Si querés varias redes, lo hace una por una (nunca en ráfaga).

## 4. Publicar en redes

Pedile al agente algo como:

> "Publicá esta foto en mi Instagram @cuenta con el texto: ..."

El agente va a:
1. Leer/armar el brief (`plantillas/brief-publicacion.json`).
2. Verificar el archivo.
3. Abrir el compositor de la red en tu Chrome.
4. Subir el archivo y completar el texto.
5. Mostrarte el borrador y **pedirte confirmación**.
6. Publicar y dejar comprobante.

Para varias piezas, usá `plantillas/cola-publicaciones.json`: el agente las
muestra primero y publica de a una, con pausa entre publicaciones.

### Modo humano (por qué no parece un robot)

- Usa tu navegador y tus sesiones reales, no un perfil vacío ni headless.
- Escribe y hace clic con pausas variables (no en ráfaga).
- Verifica con snapshot antes de cada paso.
- Publica una cosa por pedido y espera confirmación.
- **Se detiene** en CAPTCHA, 2FA o cualquier verificación de seguridad y te la deja a vos.

No se evade ninguna protección anti-bot. Si una plataforma bloquea, se avisa y se
ofrece hacerlo a mano o con su API oficial.

## 5. Testear una web

Pedile al agente:

> "Testeá https://mi-sitio.com: formulario de contacto, errores de consola y responsive."

O corré el smoke test automático:

```powershell
.\automa\scripts\test-web.ps1 -Url "https://mi-sitio.com"
```

Deja en `automa\reportes\<fecha>-<host>\`:
`snapshot.txt`, `screenshot.png`, `consola.json`, `red.json`, `lighthouse.txt` y `resumen.txt`.

Opciones: `-PageId`, `-Dispositivo mobile|desktop`, `-OutDir`, `-Stop`.

## 6. Notas y problemas comunes

- **No conecta:** confirmá Chrome abierto y `chrome://inspect` activo, o que el
  puerto `9222` responda (`http://127.0.0.1:9222/json/version`).
- **"Hay Chrome abierto" al usar perfil real:** cerrá todas las ventanas y repetí,
  o usá `-Modo aislado`.
- **La skill no se dispara:** revisá que esté en `~/.claude/skills` y reiniciá la sesión.
- **Actualizar el MCP:** el CLI avisa si hay versión nueva
  (`npm install -g chrome-devtools-mcp@latest`). La copia offline de este repo
  queda en 1.14.0 salvo que la reemplaces.
- **Rutas de archivo:** usá rutas absolutas en los briefs; `Test-Path` antes de subir.
