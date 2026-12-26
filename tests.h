#pragma once
// =====================================================================
//  tests.h — Tests unitaires embarqués (sans capteur connecté)
//  Exécutés au démarrage, résultats sur le moniteur série.
// =====================================================================
#include <Arduino.h>
#include <math.h>
#include "sensors.h"
#include "led_control.h"

int testsPassed = 0, testsFailed = 0;

void check(bool cond, const char* name) {
  if (cond) testsPassed++; else testsFailed++;
  Serial.printf("  [%s] %s\n", cond ? "PASS" : "FAIL", name);
}

bool approx(float a, float b, float eps) { return fabsf(a - b) <= eps; }

void runUnitTests() {
  Serial.println("\n=== Tests unitaires ===");

  // Conversions
  check(approx(ntcCelsiusFromMv(1650), 25.0f, 0.1f), "NTC : V = Vref/2 -> 25 C");
  check(isnan(ntcCelsiusFromMv(0)),                  "NTC : 0 mV -> invalide (NAN)");
  check(isnan(ntcCelsiusFromMv(3300)),               "NTC : Vref -> invalide (NAN)");
  check(approx(tmp36CelsiusFromMv(750), 25.0f, 0.01f), "TMP36 : 750 mV -> 25 C");
  check(approx(lightPercentFromMv(1650), 50.0f, 0.01f), "LDR : Vref/2 -> 50 %");
  check(lightPercentFromMv(5000) == 100.0f,           "LDR : borne max 100 %");

  // Simule un front avant l'installation de l'interruption GPIO.
  check(findSensor(VIBRATION_SENSOR_ID) != nullptr, "Vibration : capteur inscrit");
  check(!takeVibration(),                         "Vibration : aucun front au demarrage");
  vibrationPending = true;
  check(takeVibration(),                          "Vibration : front memorise");
  check(!takeVibration(),                         "Vibration : front consomme une seule fois");

  // Décision avec hystérésis (seuil 20, hyst 0.5, allume au-dessus)
  check(decideLed(false, 20.6f, 20, true, 0.5f) == true,  "Seuil : 20.6 > 20.5 -> ON");
  check(decideLed(true,  19.4f, 20, true, 0.5f) == false, "Seuil : 19.4 < 19.5 -> OFF");
  check(decideLed(false, 20.3f, 20, true, 0.5f) == false, "Zone morte : garde OFF");
  check(decideLed(true,  19.8f, 20, true, 0.5f) == true,  "Zone morte : garde ON");
  check(decideLed(false, 10.0f, 20, false, 0.5f) == true, "Direction below : 10 -> ON");
  check(decideLed(true,  NAN,   20, true, 0.5f) == true,  "Valeur invalide : etat inchange");

  // Couleurs
  LedColor c;
  check(parseColor("blue", c) && c == COLOR_BLUE, "parseColor insensible a la casse");
  check(!parseColor("PINK", c),                   "parseColor rejette couleur inconnue");
  check(!parseColor(nullptr, c),                  "parseColor rejette null");

  Serial.printf("=== %d OK, %d KO ===\n\n", testsPassed, testsFailed);
}
