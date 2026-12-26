#pragma once
// =====================================================================
//  buttons.h — Boutons intégrés du TTGO (anti-rebond par millis)
//  Gauche (GPIO0)  : allumer/éteindre la LED (passe en mode manuel)
//  Droite (GPIO35) : activer/désactiver le mode automatique
// =====================================================================
#include <Arduino.h>
#include "config.h"
#include "led_control.h"

struct Button {
  int pin;
  bool lastState;
  unsigned long lastChange;
};

Button btnLeft  = {PIN_BTN_LEFT,  HIGH, 0};
Button btnRight = {PIN_BTN_RIGHT, HIGH, 0};

void buttonsInit() {
  pinMode(PIN_BTN_LEFT, INPUT_PULLUP);
  pinMode(PIN_BTN_RIGHT, INPUT);      // GPIO35 : pull-up externe sur la carte
}

// Retourne true une seule fois par appui (front descendant)
bool pressed(Button& b, unsigned long now) {
  bool s = digitalRead(b.pin);
  if (s != b.lastState && now - b.lastChange > DEBOUNCE_MS) {
    b.lastChange = now;
    b.lastState = s;
    return s == LOW;
  }
  return false;
}

void buttonsLoop(unsigned long now) {
  if (pressed(btnLeft, now)) {
    autoMode = false;
    setLed(!ledOn);
    Serial.printf("[BTN] LED %s (manuel)\n", ledOn ? "ON" : "OFF");
  }
  if (pressed(btnRight, now)) {
    autoMode = !autoMode;
    Serial.printf("[BTN] Mode %s\n", autoMode ? "AUTO" : "MANUEL");
    updateAuto();
  }
}
