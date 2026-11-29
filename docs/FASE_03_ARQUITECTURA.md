# Fase 03 — Arquitectura modular

## 03.1 Jugador: locomoción y cámara
Base CI aprobada 0.7.3 (8c94ffa7e026c4621d6516c2b0ae27478759f5d8, run 45997592778). Candidata 0.7.4 / versionCode 15.
- player_locomotion.gd: política de entrada, velocidades, aceleración, gravedad y desplazamiento.
- player_camera_rig.gd: construcción de cámara, sensibilidad, suavizado, FOV, colisión y solicitud de ocultar visual.
- player_controller.gd: fachada con señales y API originales, estado del personaje, daño, combate, postura y coordinación. Conserva alias _camera, _rig y constantes por compatibilidad.
- No se cambian valores de movimiento, el orden principal del tick, modelo, arma, UI ni IA. No se añade nueva animación ni contenido.
- Pruebas nuevas: player_policy_test (ejes, velocidades, prioridades, aceleración, sensibilidad); player_camera_test (cámara real, pared, recuperación, FOV y agachado).
- Puerta: 15 suites verdes, exportación y firma verificadas. Sin mediciones físicas Android, sin garantizar actualización sobre APK instalada.
- Sin fusión en main.

## Siguientes subfases
03.2 separar ciclo táctil de HUD, conservando API y eventos.
03.3 desacoplar construcción de nivel, objetivos y entidades mediante escenas/recursos.
03.4 revisar interfaces de animación, combate e IA y criterios de aceptación. No reescribir sistemas ya probados innecesariamente.
