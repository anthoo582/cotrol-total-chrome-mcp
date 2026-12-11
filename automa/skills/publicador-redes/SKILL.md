---
name: publicador-redes
description: Publica contenido (texto, imagen, video, reel, story) en redes sociales usando el Chrome real del usuario a través de chrome-devtools MCP. Úsala cuando pidan subir, programar, publicar o postear en Instagram, Facebook, X/Twitter, TikTok, LinkedIn, YouTube, Threads, Reddit, Pinterest, o cuando pidan "subir esto a mis redes". También sirve para redactar variantes de copy por plataforma y para dejar una cola de publicaciones lista para revisar.
---

# Publicador de redes (modo humano)

Objetivo: llevar un contenido desde una carpeta local hasta una publicación real en la red social que el usuario elija, usando su **Chrome ya abierto con sus sesiones** (chrome-devtools MCP con `--autoConnect`). El usuario conserva el control: se confirma antes de publicar y se frena ante cualquier verificación de seguridad.

## Reglas de oro

1. **Nunca headless para redes.** El MCP debe estar conectado al Chrome visible del usuario (`--autoConnect`). Si el agente abrió un navegador propio, pedir reconexión.
2. **Una acción a la vez.** `take_snapshot` → actuar sobre un `uid` → `wait_for`/nuevo snapshot → verificar. No encadenar a ciegas.
3. **Ritmo humano, no ráfaga.** Entre acciones esperar 800–2500 ms con variación. Escribir texto con `type_text` (teclado real) o `fill` según el campo. No publicar más de 1 pieza cada pocos minutos por cuenta.
4. **Nada de evasión de seguridad.** Si aparece CAPTCHA, verificación de identidad, 2FA, "confirma que eres humano" o aviso de inicio de sesión sospechoso: **detenerse**, avisar al usuario y pedirle que lo resuelva él. No intentar saltarlo, no usar servicios de CAPTCHA.
5. **Confirmar antes de publicar.** Mostrar el resumen final (plataforma, cuenta, texto, archivo, visibilidad) y esperar un "sí". Nunca publicar por iniciativa propia ni en bucle.
6. **Nada de spam.** Un post por pedido. No repetir, no etiquetar cuentas ajenas sin pedido, no automatizar follows/comentarios/DMs.
7. **Respetar la plataforma.** Si la red no permite automatización o limita la cuenta, avisar y ofrecer la alternativa (publicar a mano o usar su API oficial).

## Convención de archivos del proyecto

- `automa/plantillas/brief-publicacion.json`: brief de una pieza (qué se publica y dónde).
- `automa/plantillas/cola-publicaciones.json`: varias piezas en lote para revisar antes de publicar.
- Los archivos multimedia (imagen/video) los referencia el brief por ruta absoluta. Verificar que existan con `Test-Path` antes de empezar.

## Flujo general

1. **Leer el brief.** Si el usuario no lo dio, preguntar: plataforma(s), cuenta, texto, archivo(s), tipo (post/reel/story/video), visibilidad y si es publicar ya o dejar listo.
2. **Verificar archivos.** Comprobar tamaño y extensión; para video confirmar duración/relación de aspecto cuando la plataforma lo exige (ej. Reel vertical).
3. **Listar páginas y abrir la plataforma.** `list_pages`; si no hay, `new_page` con la URL del compositor. Nunca reutilizar una pestaña de otra tarea sin mirar antes.
4. **Iniciar sesión / verificar cuenta.** `take_snapshot`; si muestra "Iniciar sesión", frenar y pedir al usuario. Si hay varias cuentas, confirmar cuál.
5. **Cargar archivo.** Localizar el input de archivo en el snapshot y usar `upload_file` con la ruta absoluta.
6. **Completar el compositor.** Texto, título, descripción, hashtags, ubicación, visibilidad y opciones propias de la plataforma. Ver la sección por plataforma.
7. **Verificar el borrador.** `take_screenshot` del compositor. Leer lo cargado y el texto. Corregir si algo quedó mal.
8. **Confirmar con el usuario** usando el resumen (paso 5 de reglas de oro).
9. **Publicar.** Click en el botón final. `wait_for` el cartel de éxito. `take_screenshot` como comprobante.
10. **Cerrar.** Reportar URL de la publicación si se puede obtener, o el comprobante.

## Recetas por plataforma

Los selectores cambian seguido. **Siempre** ubicar elementos por su rol/nombre en `take_snapshot` (botón "Crear", "Publicar", "Compartir", "Subir video", etc.), no por CSS. Las URLs y el orden de pasos sirven de guía.

### Instagram (instagram.com)
- Composer: https://www.instagram.com/ → botón "Crear" (icono +, barra lateral o superior).
- Elegir "Publicación" (Post), arrastrar o "Seleccionar del equipo" → `upload_file` en el input `type=file`.
- Avanzar: recorte → filtro → pie de foto (caption con hashtags) → "Compartir".
- Reel: https://www.instagram.com/reel/ o "Reel" en el menú Crear; el video debe ser vertical (9:16).
- Story: "Historia" en Crear. No tiene caption persistente; se agrega texto encima.
- Notas: Instagram web a veces pide "Publicar en la app" para ciertas piezas; si bloquea, avisar. Verificar que el archivo sea JPG/PNG/MP4.

### Facebook (facebook.com)
- Composer: https://www.facebook.com/ → "¿Qué estás pensando?" (o "Foto/video" para media).
- `upload_file` en el input de foto/video. Escribir el texto. Si hay selector de audiencia (Público/Amigos), confirmarlo con el usuario.
- Botón "Publicar".
- Alternativa para varias páginas/negocio: https://business.facebook.com/latest/composer.

### X / Twitter (x.com)
- Composer: https://x.com/compose/post (o botón "Post").
- Escribir texto (respetar 280 caracteres salvo cuenta verificada). Adjuntar media con el botón de imagen → `upload_file` → elegir el archivo.
- Botón "Post".
- Hilos: si el brief pide hilo, publicar el primero y responder al propio post con los siguientes.

### TikTok (tiktok.com)
- Upload: https://www.tiktok.com/upload (o "Subir" en la barra superior).
- `upload_file` en el input del video. Esperar procesamiento (puede tardar) con `wait_for`.
- Completar descripción con hashtags, elegir portada y "Quién puede ver este video".
- Botón "Publicar". Si pide "Permitir a TikTok publicar", activarlo.

### LinkedIn (linkedin.com)
- Composer: https://www.linkedin.com/feed/ → "Empezar publicación" (Start a post).
- Escribir texto; botón de imagen/video → `upload_file`.
- Si es video, esperar la carga. Botón "Publicar".

### YouTube (studio.youtube.com)
- Crear: https://studio.youtube.com → "Crear" → "Subir videos" → `upload_file` en el input del video.
- Completar título, descripción, miniatura, "No es contenido para niños", visibilidad (Público/No listado/Privado).
- Botón "Publicar" (o "Programar" si el brief pide fecha).
- La subida puede tardar: usar `wait_for` del texto "Procesando" o "Se publicó".

### Threads (threads.net)
- Composer: https://www.threads.net/ → botón de crear/publicar. Texto + adjuntar imagen. Botón "Publicar".

### Reddit (reddit.com)
- Submit: https://www.reddit.com/submit. Elegir subreddit, título, tipo (texto/imagen/enlace), cargar media si aplica.
- Confirmar reglas del subreddit con el usuario. Botón "Post".

### Pinterest (pinterest.com)
- Crear Pin: https://www.pinterest.com/pin-builder/ o botón "Crear". Subir imagen, título, descripción, tablero. Botón "Publicar".

## Copy por plataforma

Si el brief trae un texto base, adaptarlo por red y mostrarlo antes de publicar:
- X: corto, 1–3 líneas, hashtags mínimos.
- Instagram: gancho en la primera línea, salto de línea, 3–8 hashtags al final.
- LinkedIn: tono profesional, párrafos cortos, sin exceso de hashtags.
- TikTok: frase directa + 3–6 hashtags.
- YouTube: título claro + descripción con enlaces y capítulos.
- Facebook: cercano, puede ser más largo.
- No inventar datos, precios ni afirmaciones. Si falta info, preguntar.

## Errores frecuentes y qué hacer

- **No aparece el input de archivo:** el botón abre el diálogo nativo fuera del DOM. Buscar un `<input type="file">` en el snapshot; si no está, usar el que queda oculto vía `evaluate_script` para listar inputs y luego `upload_file` sobre ese `uid`.
- **La imagen no queda:** esperar a ver la miniatura con `wait_for`/snapshot; si no aparece, reintentar una vez.
- **Sesión vencida / login:** frenar y pedir al usuario.
- **CAPTCHA o "verifica que eres humano":** frenar. No reintentar en bucle.
- **Error de formato/dimensiones:** informar los requisitos de la plataforma y pedir el archivo correcto.
- **Límite de publicaciones / rate limit:** detener la cola y avisar.

## Cola de publicaciones

Si el usuario pide varias, usar `automa/plantillas/cola-publicaciones.json`. Recorrer en orden, pero:
- Mostrar primero la lista completa y el texto de cada una para aprobación.
- Publicar una, verificar, y esperar unos minutos antes de la siguiente.
- Nunca lanzar todas seguidas.
