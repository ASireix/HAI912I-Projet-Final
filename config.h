#pragma once
// =====================================================================
//  config.h — Toutes les constantes du projet (broches, seuils, timings)
// =====================================================================

#define FW_VERSION "1.0.0"

// ---------- Broches (capteurs sur ADC1 : ADC2 est inutilisable avec le Wi-Fi) ----------
#define PIN_TEMP        33   // capteur de température (ADC1)
#define PIN_LIGHT       32   // photorésistance (ADC1)
#define PIN_VIBRATION   21   // contact de vibration vers GND
#define PIN_LED_R       25
#define PIN_LED_G       26
#define PIN_LED_B       27
#define PIN_BTN_LEFT     0   // bouton intégré gauche (actif à LOW)
#define PIN_BTN_RIGHT   35   // bouton intégré droit (actif à LOW, entrée seule)

#define LED_COMMON_ANODE true  // anode commune : LOW = allumé

// ---------- Type de capteur de température (à adapter au kit) ----------
#define TEMP_SENSOR_NTC    1   // thermistance NTC 10k en pont diviseur
#define TEMP_SENSOR_TMP36  2   // capteur analogique TMP36
#define TEMP_SENSOR_TYPE   TEMP_SENSOR_NTC

// Paramètres NTC (montage : 3.3V -- R_FIXED -- ADC -- NTC -- GND)
#define NTC_R_FIXED    10000.0f
#define NTC_R_NOMINAL  10000.0f   // résistance à 25 °C
#define NTC_T_NOMINAL  25.0f
#define NTC_BETA       3950.0f    // coefficient Beta (voir datasheet)

#define VREF_MV        3300.0f

// ---------- Acquisition ----------
#define SENSOR_SAMPLES     5      // moyenne sur N lectures
#define SENSOR_PERIOD_MS   2000
#define DISPLAY_PERIOD_MS  1000
#define VIBRATION_ALERT_MS 3000
#define WIFI_RETRY_MS      5000
#define DEBOUNCE_MS        50

// ---------- Logique de seuil ----------
#define HYSTERESIS         0.5f   // zone morte autour du seuil
