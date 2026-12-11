# Medidor de Decibelios / Decibel Meter

Medidor de nivel sonoro para iPhone, iPad, Apple Watch y Mac.

- Medición con `AVAudioEngine`, ponderación A (IEC 61672) o Z, constante de tiempo *Fast* (125 ms) y Leq energético.
- Calibración manual (±20 dB) contra un sonómetro de referencia.
- Gráfica del último minuto, mínimo/promedio/máximo y límite de exposición diaria (NIOSH).
- Grabación de audio opcional, solo con consentimiento y guardada únicamente en el dispositivo.
- Idiomas: inglés, español, francés, alemán, italiano, portugués (Brasil), japonés, coreano, chino simplificado y ruso.

Las traducciones se generan con `python3 scripts/translations.py`.

En compilaciones Debug, los argumentos `-DemoMode`, `-DemoRecording`, `-ShowSettings` y `-AutoStart` facilitan las capturas de pantalla.
