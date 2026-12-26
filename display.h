#pragma once
// =====================================================================
//  display.h — Affichage sur l'écran TFT 240x135 (TFT_eSPI)
//  Dans TFT_eSPI/User_Setup_Select.h, activer Setup25_TTGO_T_Display.h
// =====================================================================
#include <TFT_eSPI.h>
#include <WiFi.h>
#include "sensors.h"
#include "led_control.h"

TFT_eSPI tft = TFT_eSPI();

void displayInit() {
  tft.init();
  tft.setRotation(1);               // paysage
  tft.fillScreen(TFT_BLACK);
  pinMode(TFT_BL, OUTPUT);
  digitalWrite(TFT_BL, HIGH);       // rétroéclairage
}

uint16_t ledTftColor() {
  if (!ledOn) return TFT_DARKGREY;
  switch (ledColor) {
    case COLOR_RED:  return TFT_RED;
    case COLOR_BLUE: return TFT_BLUE;
    default:         return TFT_GREEN;
  }
}

void displayPainFace() {
  tft.fillScreen(TFT_BLACK);
  tft.fillCircle(120, 63, 49, TFT_YELLOW);

  // Yeux plissés et bouche crispée.
  tft.drawWideLine(91, 44, 108, 54, 4, TFT_BLACK, TFT_YELLOW);
  tft.drawWideLine(108, 54, 91, 64, 4, TFT_BLACK, TFT_YELLOW);
  tft.drawWideLine(149, 44, 132, 54, 4, TFT_BLACK, TFT_YELLOW);
  tft.drawWideLine(132, 54, 149, 64, 4, TFT_BLACK, TFT_YELLOW);
  tft.fillRoundRect(98, 76, 44, 19, 8, TFT_BLACK);
  tft.fillRoundRect(102, 79, 36, 7, 3, TFT_WHITE);
}

void displayUpdate() {
  char buf[40];
  tft.setTextPadding(110);          // efface l'ancien texte sans fillScreen (pas de scintillement)

  tft.setTextColor(TFT_CYAN, TFT_BLACK);
  tft.drawString("IoT TTGO v" FW_VERSION, 5, 3, 2);

  tft.setTextColor(TFT_WHITE, TFT_BLACK);
  tft.drawString("Temp", 5, 25, 2);
  snprintf(buf, sizeof(buf), isnan(sensors[0].value) ? "--" : "%.1f C", sensors[0].value);
  tft.setTextColor(TFT_YELLOW, TFT_BLACK);
  tft.drawString(buf, 5, 42, 4);

  tft.setTextColor(TFT_WHITE, TFT_BLACK);
  tft.drawString("Lumiere", 5, 70, 2);
  snprintf(buf, sizeof(buf), "%.0f %%", sensors[1].value);
  tft.setTextColor(TFT_YELLOW, TFT_BLACK);
  tft.drawString(buf, 5, 87, 4);

  tft.setTextColor(TFT_WHITE, TFT_BLACK);
  snprintf(buf, sizeof(buf), "LED: %s", ledOn ? "ON" : "OFF");
  tft.drawString(buf, 130, 25, 2);
  tft.fillCircle(220, 32, 7, ledTftColor());

  snprintf(buf, sizeof(buf), "Mode: %s", autoMode ? "AUTO" : "MANUEL");
  tft.drawString(buf, 130, 47, 2);
  snprintf(buf, sizeof(buf), "Seuil: %s%.1f", threshold.onAbove ? ">" : "<", threshold.value);
  tft.drawString(buf, 130, 69, 2);
  const Sensor& vibration = *findSensor(VIBRATION_SENSOR_ID);
  tft.drawString(vibration.value > 0 ? "Vibr. : oui" : "Vibr. : non", 130, 91, 2);

  tft.setTextPadding(235);
  tft.setTextColor(TFT_LIGHTGREY, TFT_BLACK);
  if (WiFi.status() == WL_CONNECTED)
    tft.drawString(WiFi.localIP().toString(), 5, 117, 2);
  else
    tft.drawString("Wi-Fi: connexion...", 5, 117, 2);
}
