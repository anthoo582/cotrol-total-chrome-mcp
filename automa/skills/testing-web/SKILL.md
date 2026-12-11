---
name: testing-web
description: Prueba y valida sitios y aplicaciones web usando chrome-devtools MCP. Úsala cuando pidan testear una web, hacer smoke tests, probar formularios o flujos, revisar errores de consola, requests fallidos, responsive, accesibilidad, rendimiento/Lighthouse, o generar un reporte de QA. También para verificar un deploy, una landing, un checkout o un formulario de contacto.
---

# Testing web (QA con Chrome DevTools MCP)

Objetivo: recorrer una web como lo haría una persona, encontrar problemas reales y dejar un reporte claro y accionable. Se trabaja sobre el Chrome conectado por MCP.

## Reglas

1. **Un flujo por vez.** `navigate_page` → `wait_for` → `take_snapshot` → interactuar con `uid` → verificar.
2. **Evidencia.** Guardar capturas y logs en `automa/reportes/<fecha>-<sitio>/`. Para salidas grandes usar `filePath`.
3. **No destructivo.** No borrar datos reales ni enviar pagos/mails reales salvo que el usuario lo autorice. Usar datos de prueba.
4. **No inventar resultados.** Un check está OK solo si lo observaste en snapshot/screenshot/logs.
5. **Frenar en login/2FA/pagos** que necesiten intervención humana y pedir al usuario.

## Flujo de trabajo

### 1. Preparar
- Confirmar URL(s) y alcance (qué flujos importan).
- Crear carpeta de salida: `New-Item -ItemType Directory -Force automa/reportes/<fecha>-<sitio>`.
- `list_pages`; abrir con `new_page` o `navigate_page`.

### 2. Línea base (por página)
- `navigate_page` con `timeout` razonable (p. ej. 30000).
- `wait_for` algo propio de la página (título, texto clave) para confirmar que cargó.
- `take_screenshot` (viewport) y `take_screenshot` `fullPage=true`.
- `take_snapshot` → guardar como evidencia y para obtener `uid`.
- Chequear consola: `list_console_messages --types error --types warn`.
- Chequear red: `list_network_requests` y detectar 4xx/5xx o requests fallidos.

### 3. Funcional (formularios y flujos)
Para cada flujo que pida el usuario:
- `take_snapshot`, ubicar campos por rol/nombre.
- `fill`/`type_text` con datos de prueba; `press_key` para Enter/Tab si aplica.
- Enviar y `wait_for` el resultado esperado.
- Verificar mensajes de éxito/error visibles en el snapshot.
- Captura del estado final.

Checklist típico de formulario:
- Campos obligatorios vacíos → muestra validación.
- Email inválido → muestra error.
- Envío válido → confirma y no recarga en loop.
- Botones deshabilitados durante envío (si corresponde).
- Persistencia: recargar y ver si el estado tiene sentido.

### 4. Responsive / móvil
- `emulate` con `viewport` móvil (p. ej. `390x844x3,mobile,touch`) y `colorScheme`.
- Revisar overflow horizontal, menú hamburguesa, legibilidad, tap targets.
- Captura móvil. Recordar que `emulate` reemplaza toda la emulación en cada llamada: pasá todo junto.

### 5. Accesibilidad
- Usar `skill` a11y si está disponible, o `lighthouse_audit` (incluye a11y).
- Revisar roles/nombres en `take_snapshot`: botones sin nombre, imágenes sin alt, labels de formulario.
- Reportar los nodos concretos (uid/nombre), no generalidades.

### 6. Performance
- `lighthouse_audit --mode navigation --device mobile --outputDirPath <carpeta>`.
- O `performance_start_trace --reload true --autoStop true`, y leer insights (`LCP`, `CLS`, `INP`).
- Reportar números reales (LCP ms, score) y el elemento culpable si aplica.

### 7. Reporte
Completar `automa/plantillas/reporte-test.md` y guardarlo en la carpeta de salida como `reporte.md`. Incluir:
- Resumen ejecutivo (pasa/falla, riesgos).
- Tabla de checks con estado, evidencia (archivo) y severidad.
- Bugs reproducibles con pasos exactos.
- Capturas referenciadas por ruta.

## Aserciones con evaluate_script

Prefiere snapshot para interacción; usa `evaluate_script` para datos duros:

```js
() => ({
  title: document.title,
  url: location.href,
  h1: document.querySelectorAll('h1').length,
  imagesSinAlt: [...document.images].filter(i => !i.alt).length,
  overflowX: document.documentElement.scrollWidth > window.innerWidth,
  hayFooter: !!document.querySelector('footer'),
})
```

```js
() => performance.getEntriesByType('navigation').map(n => ({
  domContentLoaded: Math.round(n.domContentLoadedEventEnd),
  load: Math.round(n.loadEventEnd),
}))
```

```js
() => [...document.querySelectorAll('a[href]')].map(a => a.href)
  .filter(h => h.startsWith('http') && new URL(h).origin !== location.origin)
```

## Smoke test rápido (CLI)

Para una pasada automática inicial sin el agente, correr:

```powershell
.\automa\scripts\test-web.ps1 -Url "https://mi-sitio.com"
```

Genera snapshot, captura, errores de consola y auditoría Lighthouse en la carpeta de salida.

## Severidad de hallazgos
- **Bloqueante:** no se puede completar el objetivo (form no envía, 5xx, login roto).
- **Alto:** error visible o pérdida de datos/estado.
- **Medio:** error de consola, request fallido no crítico, layout roto en un breakpoint.
- **Bajo:** detalle visual, texto, warning.

## Errores comunes
- **Página no carga / timeout:** probar `ignoreCache`, revisar red y consola; si hay cert raro, consultar antes de usar `--acceptInsecureCerts`.
- **Elemento no encontrado:** tomar snapshot nuevo (la página pudo cambiar) antes de asumir que falta.
- **Click no avanza:** puede estar tapado por un modal/cookie banner; cerrarlo primero con su botón.
- **Login requerido:** frenar y pedir sesión al usuario; no intentar credenciales.
