# Configuración de compra Premium de Kosto

## Producto que debe crearse en Google Play Console

- **ID del producto:** `kosto_remove_ads`
- **Tipo:** producto de compra única no consumible.
- **Nombre sugerido:** Kosto sin anuncios.
- **Precio inicial sugerido:** $49.00 MXN.
- **Beneficio:** eliminar todos los banners y anuncios intersticiales de Kosto de forma permanente.

El ID debe coincidir exactamente con `KostoPremiumService.removeAdsProductId`. No debe cambiarse después de publicar compras, porque las compras existentes están asociadas a ese identificador.

## Configuración y pruebas

1. En Play Console, abre la aplicación Kosto (`com.example.kosto`).
2. Entra a **Monetizar con Google Play → Productos → Productos de compra única**.
3. Crea y activa el producto con el ID `kosto_remove_ads`.
4. Configura el precio regional. El precio que se muestra dentro de Kosto se obtiene directamente de Google Play, no está escrito en el código.
5. Sube una compilación que incluya la dependencia `in_app_purchase` a una pista de pruebas de Google Play.
6. Añade las cuentas que harán las pruebas como testers de licencia y utiliza la aplicación instalada desde Google Play.
7. Comprueba compra, cancelación, cierre de la app, reapertura y restauración desde otra instalación con la misma cuenta.

La compra debe probarse desde una compilación instalada mediante Google Play. Una ejecución local de Android Studio no reproduce por sí sola todo el flujo de facturación de producción.

## Estado de seguridad antes del lanzamiento comercial

La integración actual procesa los estados `purchased` y `restored` emitidos por la tienda, completa la transacción y conserva localmente el derecho para que los anuncios se oculten sin conexión.

Antes de habilitar ventas a usuarios reales, se recomienda añadir verificación del token de compra en un backend propio mediante la Google Play Developer API. El estado guardado en el dispositivo es una caché de experiencia de usuario, no una prueba criptográfica de propiedad. También se debe contemplar la revocación o el reembolso de compras.

## iOS

El código usa el mismo identificador de producto a través de la API multiplataforma de Flutter. Para vender en iOS también será necesario crear el producto equivalente en App Store Connect y completar la configuración de compras dentro de la app de Apple. La configuración de Google Play no habilita automáticamente las compras de App Store.
