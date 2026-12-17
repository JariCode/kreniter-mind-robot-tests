// Coding AI -testien aineisto: pieni laskin, jonka rivit testit tuntevat.
// Älä muuta tätä tiedostoa: testit tarkistavat sen rivinumerot ja sisällön.

function laskeYhteen(a, b) {
  return a + b
}

function kerro(a, b) {
  return a * b
}

// Tunnistesana tekstihakuun: KRENITER_HAKUSANA_42
const ALENNUSPROSENTTI = 17

function hintaAlennuksella(hinta) {
  return hinta - (hinta * ALENNUSPROSENTTI) / 100
}

module.exports = { laskeYhteen, kerro, hintaAlennuksella }
