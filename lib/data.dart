// Date de referință: specii, densități, coeficienți lemn de foc.

const species = [
  'Fag', 'Stejar', 'Gorun', 'Molid', 'Brad', 'Pin', 'Salcâm',
  'Frasin', 'Carpen', 'Plop', 'Tei', 'Cireș', 'Nuc', 'Paltin',
];

const speciesEn = {
  'Fag': 'Beech', 'Stejar': 'Oak', 'Gorun': 'Sessile oak', 'Molid': 'Spruce',
  'Brad': 'Fir', 'Pin': 'Pine', 'Salcâm': 'Acacia', 'Frasin': 'Ash',
  'Carpen': 'Hornbeam', 'Plop': 'Poplar', 'Tei': 'Linden', 'Cireș': 'Cherry',
  'Nuc': 'Walnut', 'Paltin': 'Maple',
};

/// [densitate bazală kg/m³ (masă uscată / volum verde),
///  umiditate lemn proaspăt tăiat % (bază uscată, ca la umidometru),
///  contragere volumică totală]
const woodData = <String, List<double>>{
  'Fag': [560, 75, .18],
  'Stejar': [560, 75, .13],
  'Gorun': [570, 70, .13],
  'Molid': [380, 100, .12],
  'Brad': [360, 110, .115],
  'Pin': [430, 100, .12],
  'Salcâm': [650, 45, .12],
  'Frasin': [560, 50, .13],
  'Carpen': [640, 60, .19],
  'Plop': [350, 120, .12],
  'Tei': [420, 90, .15],
  'Cireș': [500, 70, .11],
  'Nuc': [550, 75, .135],
  'Paltin': [520, 70, .115],
};

const _defWood = [500.0, 80.0, .13];

List<double> wd(String sp) => woodData[sp] ?? _defWood;

double defaultMoisture(String sp) => wd(sp)[1];

/// Densitatea (kg/m³) la umiditatea u (%). Sub 30% ține cont de contragere.
double density(String sp, double u) {
  final w = wd(sp);
  final q = u / 100;
  var r = w[0] * (1 + q);
  if (q < .3) r = r / (1 - w[2] * (.3 - q) / .3);
  return r;
}

/// Sortimente lemn de foc: [min, max, implicit] coeficient ster → m³ masă.
const firewoodFactors = <List<double>>[
  [.55, .68, .62], // foioase rotund sub 24 cm
  [.66, .75, .70], // rășinoase rotund sub 24 cm
  [.55, .68, .62], // despicat paletat
  [.55, .55, .55], // despicat vrac
  [.48, .58, .53], // resturi lemn / laturoaie
];

double clampFactor(int i, double k) {
  final f = firewoodFactors[i];
  if (k <= 0) return f[2];
  return k.clamp(f[0], f[1]).toDouble();
}

const quickLengths = [2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0];
const quickThickness = [2.0, 2.2, 2.5, 3.0, 4.0, 5.0, 7.0, 8.0, 10.0, 12.0, 14.0, 15.0];

/// Prețuri afișate pe ecranul Pro când magazinul nu răspunde (doar orientativ).
const fallbackPrices = {
  'RON': [14.99, 99.0],
  'EUR': [2.99, 19.99],
  'USD': [3.49, 22.99],
  'PLN': [12.99, 89.99],
};

/// Limbile aplicației, în ordine alfabetică după numele propriu. Implicit: română.
const languages = {
  'de': 'Deutsch',
  'en': 'English',
  'es': 'Español',
  'fr': 'Français',
  'it': 'Italiano',
  'pl': 'Polski',
  'ro': 'Română',
};

/// Monedele, în ordine alfabetică. Implicit: RON.
const currencies = {
  'EUR': 'EUR (€)',
  'PLN': 'PLN (zł)',
  'RON': 'RON (lei)',
  'USD': r'USD ($)',
};
