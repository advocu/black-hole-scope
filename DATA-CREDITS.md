# Black Hole Scope — Data Credits & Provenance

Every distance, mass, sky position, and discovery date in the bundled `blackholes-data.js` snapshot comes directly from an official public astronomy archive or primary refereed publication. No numbers are estimated or fabricated; missing values remain `null` internally and display as `–`.

## Physical & Unit Assumptions
- **Distance units**: All distances are converted from published parsecs/kiloparsecs/megaparsecs to light-years using the exact IAU relation `1 pc = 3.261563777 ly` (`1 kpc = 3,261.563777 ly`, `1 Mpc = 3.261563777 Mly`). Display strings use `ly` below 1,000,000 ly and `Mly` at or above 1,000,000 ly.
- **Event-horizon diameter**: Computed as the Schwarzschild diameter of a **non-spinning** black hole: `D_s = 2 R_s = 4 G M / c² ≈ 5.9065 km × (M / M☉)`. Black hole spin is ignored. Displayed in `km` for stellar-mass black holes, `million km` below 1 AU (`1 AU = 149,597,870.7 km`), and `AU` from 1 AU upward.
- **Galactocentric coordinates**: Right ascension and declination (ICRS J2000) are converted to Galactic `(l, b)` and then to top-down galactocentric `(X, Y, Z)` with the Sun at `(-R0, 0, 0)` and `R0 = 8,277 pc = 26,995.96 ly` (GRAVITY Collaboration 2022).

## Primary Sources

### 1. ESA Gaia Data Release 4 — Dormant Black Holes
- **Title**: ESA Gaia DR4 Black Holes (`gaiadr4.bh_two_body_orbit`; Gaia Collaboration, Mazeh et al., A&A 2026, doi:10.1051/0004-6361/202662927)
- **URLs**:
  - https://www.cosmos.esa.int/web/gaia/dr4-black-holes
  - https://gea.esac.esa.int/tap-server/tap/sync (table `gaiadr4.bh_two_body_orbit`)
- **Accessed**: 2026-12-21 IST
- **Used for**: All 26 confirmed dormant binary black holes (`Gaia BH1`–`Gaia BH26`), including `Gaia BH21` (~650 ly, closest known black hole) and `Gaia BH15` (~37.4 M☉, heaviest known stellar-mass black hole in the Milky Way). Distances use the table's zero-point corrected parallax (`parallax - tentative_parallax_bias`).
- **Credit**: This work has made use of data from the European Space Agency (ESA) mission Gaia (https://www.cosmos.esa.int/gaia), processed by the Gaia Data Processing and Analysis Consortium (DPAC). ESA/Gaia/DPAC — CC BY-SA 3.0 IGO.

### 2. BlackCAT — Stellar-Mass Black Holes in X-ray Transients
- **Title**: BlackCAT: A catalogue of stellar-mass black holes in X-ray transients (Corral-Santana et al. 2016, A&A 587, A61; online transients table)
- **URLs**:
  - https://research.iac.es/proyecto/compactos/BlackCAT/transients.php
  - https://arxiv.org/abs/1510.08869 (Table 5 dynamical masses)
- **Accessed**: 2026-12-21 IST
- **Used for**: Galactic X-ray binary black hole transients with published distances or distance limits (43 entries), sky coordinates, Galactic `(l, b)`, and dynamical black hole masses from Table 5 of Corral-Santana et al. (2016).
- **Credit**: Based on the BlackCAT catalogue of stellar-mass black holes in X-ray transients, Corral-Santana et al. (2016, A&A 587, A61), hosted at Instituto de Astrofísica de Canarias (IAC).

### 3. Cygnus X-1 — VLBA Parallax & Gaia DR3 Position
- **Title**: Cygnus X-1 contains a 21–solar mass black hole—Implications for massive star winds (Miller-Jones et al. 2021, Science 371, 1046) + ESA Gaia DR3 TAP position for HDE 226868
- **URLs**:
  - https://arxiv.org/abs/2102.09091
  - https://gea.esac.esa.int/tap-server/tap/sync (table `gaiadr3.gaia_source`)
- **Accessed**: 2026-12-21 IST
- **Used for**: Distance (`2.22 +0.18/-0.17 kpc`), mass (`21.2 ± 2.2 M☉`), and ICRS coordinates for persistent high-mass X-ray binary Cygnus X-1.
- **Credit**: Miller-Jones et al. (2021), Science 371, 1046; ESA/Gaia/DPAC.

### 4. OGLE-2011-BLG-0462 — Isolated Microlensing Black Hole
- **Title**: An Isolated Stellar-Mass Black Hole Detected Through Astrometric Microlensing (Sahu et al. 2022, ApJ 933, 83)
- **URL**: https://arxiv.org/abs/2201.13296
- **Accessed**: 2026-12-21 IST
- **Used for**: Coordinates, distance (`1.58 ± 0.18 kpc`), and mass (`7.1 ± 1.3 M☉`) of the isolated microlensing black hole OGLE-2011-BLG-0462.
- **Credit**: Sahu et al. (2022), ApJ 933, 83 (HST / OGLE / MOA).

### 5. GWOSC — LIGO/Virgo/KAGRA Gravitational-Wave Mergers
- **Title**: Gravitational Wave Open Science Center (GWOSC) Event API (`allevents`, up to GWTC-6.0)
- **URL**: https://gwosc.org/eventapi/json/allevents/
- **Accessed**: 2026-12-18 IST (baseline official GWOSC snapshot from 2026-12-18 IST; live TLS retry failed on 2026-12-21 IST)
- **Used for**: 30 newest confident binary black hole (BBH) mergers on Page 2 (`latest`), deduped by `commonName` keeping highest version / latest official GWTC catalog, both component masses > 3 M☉, using luminosity distance and final remnant mass.
- **Credit**: This research has made use of data or software obtained from the Gravitational Wave Open Science Center (gwosc.org), a service of the LIGO Scientific Collaboration, the Virgo Collaboration, and KAGRA.

### 6. Sagittarius A* — GRAVITY Collaboration
- **Title**: Mass distribution in the Galactic Center based on interferometric astrometry of multiple stellar orbits (GRAVITY Collaboration, Abuter et al. 2022, A&A 657, L12)
- **URL**: https://doi.org/10.1051/0004-6361/202142465
- **Accessed**: 2026-12-21 IST
- **Used for**: Galactic Center distance `R0 = 8,277 ± 33 pc` (`26,996 ly`) and Sgr A* mass `4.297 ± 0.012 million M☉`.
- **Credit**: GRAVITY Collaboration (Abuter et al. 2022, A&A 657, L12).

### 7. M87* — Event Horizon Telescope Collaboration
- **Title**: First M87 Event Horizon Telescope Results. I & VI (EHT Collaboration 2019, ApJL 875, L1 & L6)
- **URL**: https://doi.org/10.3847/2041-8213/ab0ec7
- **Accessed**: 2026-12-21 IST
- **Used for**: M87* distance (`16.8 ± 0.8 Mpc`, `54.8 Mly`) and mass (`6.5 ± 0.7 billion M☉`).
- **Credit**: Event Horizon Telescope Collaboration (2019), ApJL 875, L1 & L6.

### 8. Nearby Supermassive Black Holes — van den Bosch (2016) & NASA/IPAC NED
- **Title**: Unification of the Fundamental Plane and Super Massive Black Hole Masses (van den Bosch 2016, ApJ 831, 134; Table 2) and NASA/IPAC Extragalactic Database (NED) ObjectLookup
- **URLs**:
  - https://arxiv.org/abs/1606.01246
  - https://ned.ipac.caltech.edu/srs/ObjectLookup
- **Accessed**: 2026-12-21 IST
- **Used for**: Distances and dynamical/maser black hole masses for 18 nearby extragalactic SMBHs (M31*, M32*, Circinus*, Centaurus A*, M81*, NGC 4945*, NGC 4395*, M94*, M64*, M106*, NGC 3115*, Sombrero* M104, M105*, NGC 3377*, NGC 3384*, M60*, M49*, M84*), plus J2000 sky coordinates for all 20 SMBH hosts from NED.
- **Credit**: van den Bosch (2016), ApJ 831, 134; NASA/IPAC Extragalactic Database (NED), operated by the Jet Propulsion Laboratory, California Institute of Technology, under contract with NASA.

### 9. IAU Constellation Boundaries
- **Title**: Identification of a Constellation from a Position (Roman 1987, PASP 99, 695; CDS VI/42; IAU Delporte 1930 B1875 boundaries)
- **URL**: https://cdsarc.cds.unistra.fr/viz-bin/Cat?VI/42
- **Accessed**: 2026-12-21 IST (via astropy `constellation_data_roman87.dat`)
- **Credit**: Nancy G. Roman (1987), PASP 99, 695; International Astronomical Union.
