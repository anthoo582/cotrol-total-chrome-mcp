---
name: control-chrome
description: Control total del Chrome del usuario a través de chrome-devtools MCP. Úsala cuando pidan "controlá mi Chrome", "usá mi sesión", "abrí esta página", "hacé clic", "completá este formulario", "bajá/subí este archivo", "sacá captura", "leé la consola", "imitá un celular", o cualquier acción concreta dentro de un sitio con la sesión ya iniciada del usuario. También es la puerta de entrada para publicar videos en redes.
---

# Control total de Chrome

Esto no abre un navegador nuevo: maneja **el Chrome que el usuario ya tiene abierto**, con sus sesiones, cookies y logins. Por eso puede entrar a Gmail, YouTube, Instagram, un banco, un panel interno, etc., sin volver a pedir contraseña.

## Antes de actuar

1. Verificar conexión con `list_pages`.
   - Si falla con "Could not connect": pedir que abra `chrome://inspect/#remote-debugging` y active la depuración remota (Chrome 144+), o que se conecte con `--browserUrl http://127.0.0.1:9222`. No seguir a ciegas.
2. Elegir la pestaña correcta con `list_pages`. Si la tarea es en una pestaña nueva, `new_page`; si hay varias parecidas, confirmar con el usuario cuál.
3. Tratar cada herramienta como una acción real sobre su navegador: si algo es destructivo (borrar, enviar, pagar, publicar), confirmar antes.

## Herramientas y para qué sirven

**Pestañas**
- `list_pages` — ver pestañas y sus `pageId`.
- `select_page` — fijar en cuál trabajar (y traerla al frente).
- `new_page` — abrir una URL en pestaña nueva.
- `close_page` — cerrar una pestaña.

**Navegación y lectura**
- `navigate_page` — ir a una URL, atrás/adelante, recargar.
- `take_snapshot` — árbol de accesibilidad con `uid` de cada elemento. **Es la base para hacer clic o escribir**: siempre snapshot antes de interactuar.
- `take_screenshot` — captura visible o `fullPage`.
- `evaluate_script` — correr JS y leer datos duros (título, URLs, contadores, localStorage).
- `wait_for` — esperar un texto visible (útil tras navegar o tras subir un video).

**Interacción**
- `click` — click en un `uid` (soporta doble click).
- `fill` — escribir en input/textarea/select.
- `type_text` — teclado real en el campo enfocado (mejor para textos largos y para "modo humano").
- `press_key` — atajos y teclas (Enter, Tab, Control+A…).
- `hover`, `drag` — pasar el mouse / arrastrar.
- `upload_file` — adjuntar archivos locales a un `<input type=file>`. Acepta rutas absolutas de la máquina del usuario.

**Diagnóstico**
- `list_console_messages` / `get_console_message` — errores y logs.
- `list_network_requests` / `get_network_request` — requests, estados, headers, cuerpos.
- `emulate` — viewport móvil, user-agent, red lenta, dark mode (reemplaza toda la emulación en cada llamada).
- `lighthouse_audit` — accesibilidad, SEO, buenas prácticas.
- `performance_start_trace` / `performance_stop_trace` — LCP, CLS, INP.

## Patrón de trabajo (bucle)

```
list_pages -> select_page (o new_page)
navigate_page -> wait_for texto esperado
take_snapshot -> elegir uid
click / fill / type_text / upload_file / press_key
wait_for resultado -> take_snapshot para verificar
(captura o lectura de consola/red si hace falta)
```

Reglas:
- Un paso por vez; verificar con snapshot después de cada acción relevante.
- Si un `uid` no aparece, tomar snapshot nuevo (la página cambió).
- Si un click no avanza, buscar y cerrar modales/cookie banners primero.
- En textos largos y formularios sensibles, preferir `type_text` y pausas reales.

## Tareas típicas

### Usar la sesión ya iniciada
No hace falta login: al estar en el Chrome del usuario, ya está logueado. Igual verificar con snapshot que la cuenta mostrada es la correcta antes de operar (sobre todo si hay varias cuentas).

### Subir un video a una red social
1. Preguntar/confirmar: red, cuenta, ruta del video, texto/título, visibilidad.
2. Verificar el archivo: `Test-Path`, extensión (mp4/mov) y tamaño. Para Reels/TikTok/Shorts, vertical (9:16).
3. Abrir el compositor de la red (`publicador-redes` tiene las URLs).
4. `take_snapshot` → localizar el input de archivo → `upload_file` con la ruta absoluta.
5. `wait_for` que aparezca la miniatura/progreso; la subida puede tardar (usar timeout amplio).
6. Escribir texto/descripción; revisar opciones (portada, visibilidad).
7. Mostrar resumen y **pedir confirmación**.
8. Publicar, `wait_for` el cartel de éxito, `take_screenshot` como comprobante.

### Descargar / guardar archivos
Usar `--filePath` y `--outputDirPath` en las herramientas que lo aceptan (capturas, snapshots, reportes). En el CLI el acceso a archivos está habilitado por defecto (`--allowUnrestrictedPaths=true`).

### Automatizar un flujo interno (panel, CRM, mail)
Igual que el bucle: snapshot → interactuar → verificar. Si hay 2FA o CAPTCHA, frenar y pedir intervención humana.

## Seguridad y límites

- **Confirmar antes de acciones irreversibles**: enviar, publicar, pagar, borrar, cambiar contraseñas.
- **No evadir CAPTCHA, 2FA ni verificaciones anti-bot.** Si aparecen, detenerse y pedirle al usuario que las resuelva.
- **No entrar a cuentas que no sean del usuario** ni operar en su nombre sin que lo haya pedido.
- **Ritmo humano**: pausas variables, sin ráfagas ni bucles masivos.
- **Datos sensibles**: no volcar contraseñas, tokens ni cookies en la respuesta. Evitar `evaluate_script` que lea secretos salvo pedido explícito.
- Si la página muestra "sesión cerrada" o pide reautenticación, no insistir: avisar.
