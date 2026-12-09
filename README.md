# Gravity Ball

Gravity Ball es un prototipo de plataformas 2D para Android hecho con Flutter y Dart. El objetivo es probar cómo se siente rodar, saltar y superar retos cortos con una bolita. El menú usa una ilustración de campo y los recorridos se dibujan con formas simples y colores de pradera.

## Qué incluye

- **Jugar** inicia el primer reto.
- **Niveles** muestra cinco recuadros sobre el mismo fondo del menú y permite iniciar cualquiera de los retos.
- **Configuración** permite elegir entre mover la bola por inclinación con el acelerómetro o usar flechas táctiles. Puedes cambiar de modo desde el menú principal o con el engranaje durante un nivel sin perder el progreso. El botón **Saltar** está disponible en ambos modos y la elección se conserva mientras la aplicación está abierta.

La cámara sigue a la bolita por recorridos que se extienden hacia la derecha. Cada nivel tiene tres objetivos verdes que aparecen en orden. Cada objetivo vale 10 puntos y el máximo por nivel es 30. Recoge los tres y cruza la bandera al final del recorrido. Empiezas cada intento con tres vidas. Tocar un obstáculo rojo o caer por un hueco cuesta una vida y devuelve la bolita al inicio, conservando los puntos recogidos en el intento. Al terminar puedes repetir el reto, avanzar si hay otro nivel o volver al menú.

Cada recorrido incorpora un reto nuevo y reordena los tramos de los niveles anteriores. El orden es fijo para cada nivel. Los pozos tienen pinchos y el juego muestra brevemente una calavera antes de reaparecer.

| Nivel | Reto nuevo |
| --- | --- |
| Primer recorrido | Saltar sobre una barrera baja. |
| Cruza el hueco | Tomar impulso y saltar antes de que termine el piso. |
| Techo bajo | Rodar por debajo de un techo rojo y saltar al salir. |
| Barrera móvil | Esperar a que suba una barrera para pasar por debajo. |
| Puente de plataformas | Encadenar saltos y aterrizajes para cruzar un hueco largo. |

## Ejecutar en Android

Necesitas Flutter, Android SDK y un dispositivo Android o emulador. Desde la raíz del proyecto:

```sh
flutter doctor
flutter pub get
flutter run
```

En un emulador puedes seleccionar **Controles táctiles**. Para evaluar la inclinación, prueba en un celular físico.

## Pruebas y APK

```sh
flutter analyze
flutter test
flutter build apk --debug
```

La APK se genera en `build/app/outputs/flutter-apk/app-debug.apk`. Para validar el prototipo, prueba ambos modos de control, completa los cinco retos y comprueba que los choques y las caídas descuenten vidas.

## Código

- `lib/game.dart` contiene la física, las colisiones y las reglas de los retos.
- `lib/main.dart` contiene los menús, los controles y el dibujo del tablero.

El proyecto parte del material didáctico **Gravity Ball** de Juan Pablo Zaldumbide, creado para practicar sensores en Desarrollo de Aplicaciones Móviles.

