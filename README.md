# Gravity Ball

**Gravity Ball** es un videojuego de plataformas 2D hecho con Flutter y Dart para Android y navegador. En cada nivel, el objetivo es guiar una bolita por un recorrido lateral, recoger las tres gemas verdes y cruzar la meta. El modo **Inclinación** usa el acelerómetro del teléfono para mover la bola hacia los lados. El salto se activa con un botón.

El proyecto parte del material didáctico **Gravity Ball** de Juan Pablo Zaldumbide. El [repositorio de GitHub](https://github.com/jossuer1/juego-app) reúne el código fuente, las pruebas y los recursos del juego.

## Capturas de pantalla

| Menú principal | Partida en La pradera |
| --- | --- |
| ![Menú de Gravity Ball con los botones Jugar, Niveles y Configuración](docs/capturas/menu-principal.png) | ![La pradera con la bolita en movimiento, una roca y los indicadores de vidas, puntos, monedas y gemas](docs/capturas/la-pradera.png) |

Las capturas se tomaron de la versión web ejecutada en Chrome. La demostración del acelerómetro se graba por separado en el teléfono.

## Cómo jugar

- En el teléfono, mantén pulsada una flecha para rodar y pulsa **Saltar** con otro dedo. Mantener el salto da más altura. También puedes elegir **Inclinación** en Configuración.
- En computadora, usa **← / →** o **A / D** para moverte, **Espacio**, **↑** o **W** para saltar y **Esc** para pausar.
- Recoge las **tres gemas verdes** y cruza la bandera de meta. Cada gema verde suma 10 puntos, cada moneda suma 2 y cada gema azul de una ruta elevada suma 15.
- Pierdes una vida al tocar una trampa. Mientras tengas vidas, reapareces en el último punto de control activado y conservas los objetos recogidos en ese intento.
- Terminar un nivel desbloquea el siguiente y concede una estrella. Terminar con tres vidas añade otra, y recoger al menos una gema azul añade la tercera. El récord, las estrellas y los ajustes se guardan en el dispositivo o perfil del navegador.

| Nivel | Ambiente y retos |
| --- | --- |
| La pradera | Rocas bajas, troncos, rutas elevadas y aprendizaje del salto. |
| El bosque perdido | Pozos con espinas, troncos, barreras móviles y puentes frágiles. |
| La cueva de cristal | Cristales luminosos, techos con espinas y plataformas sobre pozos. |
| Las alturas | Montañas, plataformas móviles verticales y horizontales y barreras móviles. |
| El desafío final | Lava, mecanismos móviles y plataformas que se derrumban y se rearman. |

## Sensor utilizado

El **acelerómetro** entrega lecturas de aceleración en los ejes X, Y y Z, en m/s². El juego escucha `accelerometerEventStream` de `sensors_plus` para recibir lecturas que incluyen el efecto de la gravedad. Al inclinar el teléfono, cambia la componente de la gravedad medida sobre el eje de movimiento lateral. [Documentación de sensors_plus](https://pub.dev/packages/sensors_plus/versions/6.1.2) · [Sensores de movimiento en Android](https://developer.android.com/develop/sensors-and-location/sensors/sensors_motion)

En [`lib/game_page.dart`](lib/game_page.dart), el juego usa Y en la orientación horizontal solicitada en Android y `-X` en vertical. Limita el valor a un rango de −6 a 6 y lo pasa al motor como entrada horizontal. [`lib/game.dart`](lib/game.dart) aplica esa entrada a la velocidad de la bolita con un paso de simulación fijo. La caída y el salto se calculan con la física del juego. Si falla la lectura del sensor, aparecen los controles táctiles.

## Instalación y ejecución

### Desde el código fuente

La versión de referencia se compiló con Flutter 3.47.4 y Dart 3.13.3. Para Android, instala Android Studio con el SDK de Android y configura un emulador o conecta un teléfono con depuración USB. Para navegador, puedes usar Chrome.

```sh
git clone https://github.com/jossuer1/juego-app.git
cd juego-app
flutter doctor
flutter pub get
flutter devices
flutter run
```

Ejecuta `flutter run -d chrome` para abrir la versión web. Puedes generar sus archivos estáticos con `flutter build web` y servir la carpeta `build/web/` por HTTP.

### APK para Android

```sh
flutter build apk --debug
```

Flutter genera la APK en `build/app/outputs/flutter-apk/app-debug.apk`. Para instalarla, transfiere el archivo al teléfono y ábrelo allí, o ejecuta `adb install -r build/app/outputs/flutter-apk/app-debug.apk` con el teléfono conectado y la depuración USB activa.

La APK de Android y el video demostrativo se compartirán en la [carpeta de entrega en Google Drive](https://drive.google.com/drive/folders/196CNLDEjTjLtrE05bFnOiJiVv_BE50c8?usp=sharing).

## Arquitectura

- `lib/levels.dart` define los recorridos y su composición.
- `lib/game.dart` contiene movimiento, colisión, mecanismos, objetos y reglas.
- `lib/scene.dart` dibuja la escena, el parallax, el personaje y sus efectos.
- `lib/game_page.dart` integra el paso fijo de física a 120 Hz, la cámara, el HUD, el foco de teclado y los controles táctiles.
- `lib/main.dart` y `lib/settings.dart` contienen navegación, menús y ajustes.
- `lib/services.dart` centraliza audio y guardado del progreso.

La entrada del acelerómetro, las flechas y el teclado pasa por la pantalla de juego hacia el mismo motor. El motor actualiza la posición, las colisiones y la puntuación. `CustomPainter` dibuja el escenario con ese estado y un notificador actualiza los indicadores del HUD. Los servicios reproducen el audio y guardan ajustes, récords y desbloqueos.

## Pruebas

```sh
flutter analyze
flutter test
```

La última verificación completó 13 pruebas automatizadas. Cubren los cinco recorridos, los saltos, los puntos de control, la pausa y el desbloqueo de niveles. También se compiló la APK y se comprobó en Chrome el control con teclado, el audio y la conservación del ajuste de silencio al recargar.

## Video demostrativo

El video del juego ejecutándose en un dispositivo Android físico se compartirá junto con la APK en la [carpeta de entrega en Google Drive](https://drive.google.com/drive/folders/196CNLDEjTjLtrE05bFnOiJiVv_BE50c8?usp=sharing).

La demostración debe mostrar la selección de **Configuración → Inclinación**, el movimiento de la bolita al inclinar el teléfono a ambos lados y al menos un salto durante la partida.

## Recursos

La ilustración del menú está en `assets/images/`. Los WAV originales, incluyendo cinco pistas en bucle, están en `assets/audio/`. Para regenerarlos, ejecuta `dart tool/generate_audio.dart`. Consulta [el origen y las licencias de los recursos](assets/LICENCIAS.md).

