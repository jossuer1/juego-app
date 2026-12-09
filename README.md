# Gravity Ball

Gravity Ball es un prototipo de plataformas 2D para Android hecho con Flutter y Dart. El objetivo es probar cómo se siente rodar, saltar y superar retos cortos con una bolita. Esta primera versión usa formas geométricas para validar la jugabilidad antes de trabajar en texturas y animaciones.

## Qué incluye

- **Jugar** inicia el primer reto.
- **Niveles** permite probar cualquiera de los tres retos desde el comienzo.
- **Configuración** permite elegir entre mover la bola por inclinación con el acelerómetro o usar flechas táctiles. El botón **Saltar** está disponible en ambos modos. La elección se conserva mientras la aplicación está abierta.

Cada nivel tiene tres objetivos verdes que aparecen en orden. Cada objetivo vale 10 puntos y el máximo por nivel es 30. Empiezas cada intento con tres vidas. Chocar contra una barrera roja cuesta una vida y devuelve la bolita al punto de inicio. Al terminar puedes repetir el reto, avanzar si hay otro nivel o volver al menú.

| Nivel | Reto |
| --- | --- |
| Primer recorrido | Recoger tres objetivos sobre el piso. |
| Salto preciso | Alcanzar tres objetivos que están en el aire. |
| Cruza las barreras | Recoger los objetivos mientras saltas sobre dos barreras. |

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

La APK se genera en `build/app/outputs/flutter-apk/app-debug.apk`. Para validar el prototipo, prueba ambos modos de control, completa los tres retos y comprueba que los choques descuenten vidas.

## Código

- `lib/game.dart` contiene la física, las colisiones y las reglas de los retos.
- `lib/main.dart` contiene los menús, los controles y el dibujo del tablero.

El proyecto parte del material didáctico **Gravity Ball** de Juan Pablo Zaldumbide, creado para practicar sensores en Desarrollo de Aplicaciones Móviles.

