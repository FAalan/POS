# POS Plaza San Antonio — Instrucciones

## 1. Iniciar el servidor (PC)

Doble clic en **`iniciar-servidor.bat`** (en `C:\POS`).

- Muestra la IP de la PC (ej. `192.168.1.14:3000`) y deja la API corriendo.
- **No cierres la ventana** mientras se use el POS. La PC debe estar encendida.
- Los datos se guardan en `Api\pos.db` (haz copia de este archivo para respaldar).

Primera vez en una PC nueva: instalar Node.js (`winget install OpenJS.NodeJS.LTS`).
El script instala las dependencias solo.

## 2. Permitir el acceso desde el celular (una sola vez)

PowerShell **como administrador**:

```powershell
New-NetFirewallRule -DisplayName "POS API 3000" -Direction Inbound -Protocol TCP -LocalPort 3000 -Action Allow -Profile Private
```

(Ya está creada en esta PC. La red Wi-Fi debe estar marcada como "Privada".)

## 3. Abrir en el celular

1. Pasa `PlazaSanAntonio.apk` al celular e instálalo (permite "orígenes desconocidos").
2. Conecta el celular al **mismo Wi-Fi** que la PC.
3. Abre la app. Si no conecta, toca **Configurar servidor**, escribe la IP que muestra
   el servidor (ej. `192.168.1.14`), pulsa **Probar** y luego **Guardar**.
4. Inicia sesión (usuario admin: `admin2` / `1234`).

La IP también se puede cambiar después en **Ajustes → Servidor**.

## Si algo falla

| Problema | Solución |
|---|---|
| "Error de conexión" en el celular | Verifica que el servidor esté abierto, mismo Wi-Fi, y la IP correcta en Servidor |
| Prueba falla aunque la IP es correcta | Revisa la regla de firewall y que el Wi-Fi sea red "Privada" |
| Dejó de funcionar otro día | La IP de la PC pudo cambiar: ejecuta el servidor, mira la IP nueva y actualízala. Conviene reservar la IP en el router |
| Puerto 3000 ocupado | Cierra otra ventana del servidor ya abierta |

## Para desarrolladores

- Probar en PC (Chrome): `cd app\pos` y `flutter run -d web-server --web-port 8080`
  (Flutter 3.41.9 en `C:\src\flutter`; la web usa siempre `localhost:3000`).
- Recompilar el APK (con JDK 17 y Android SDK en `C:\src\android-sdk`):
  `cd app\pos` y `flutter build apk --release` → `build\app\outputs\flutter-apk\app-release.apk`.
