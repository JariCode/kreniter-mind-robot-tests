# Kreniter Mind – Robot Framework -testipaketti

Tämä testipaketti testaa Kreniter Mind -sovellusta automaattisesti. Testit käyttävät sovellusta selaimessa kuten oikea käyttäjä ja lähettävät pyyntöjä suoraan backendin rajapintaan. Jokaisen testin TC-numero vastaa testaussuunnitelman testitapausta.

Testipaketissa on 15 testijoukkoa ja 254 testiä. Normaaliajossa ajetaan 253 testiä, ja pyyntörajatesti (TC03-018) ajetaan erikseen.

## Testijoukot

| Testijoukko | Mitä testataan | Testitapaukset | Testejä |
|---|---|---|---|
| 01_kirjautuminen | Rekisteröinti, kirjautuminen, istunto, profiilin muokkaus, salasanan vaihto ja tilin poisto | TC01-001–009 | 9 |
| 02_paasynhallinta_api | Jokainen suojattu reitti vaatii kirjautumisen, väärennetty tunniste hylätään, webhookin väärennetty allekirjoitus hylätään | TC02-001–004, TC12-003 | 5 |
| 03_kayttajaeristys_api | Käyttäjä ei pääse toisen käyttäjän tietoihin tai tehtävätaulun sarakkeisiin, massasijoitus, poistetun käyttäjän tunniste, projektiton taulu | TC02-005–016, TC02-018–019, TC05-035 | 15 |
| 04_injektiot_validointi_api | NoSQL-injektiot, XSS (myös sarakkeen nimessä), sarakkeiden validointi, prototyyppisaastutus, syötteiden validointi, CORS, virheilmoitukset, pyyntöraja | TC03-001–013, TC03-015–018, TC03-021–022, TC05-003, TC09-005–006 | 22 |
| 05_projektit | Projektien luonti, muokkaus, poisto, kokonaisaika ja sarakevalinnat | TC04-001–009, TC04-012–015 | 13 |
| 06_tehtavat | Tehtävät, alatehtävät, tilan (sarakkeen) vaihto valikosta ja raahaamalla, tilan ja päivämäärien yhtenäisyys, No project -valinta | TC05-001–002, TC05-004–011, TC05-014–017 | 14 |
| 07_ajanseuranta | Ajastin, aikakirjaukset, Time-sivu ja sen projektivalinta | TC06-001–012, TC06-015–016 | 14 |
| 08_muistiinpanot | Muistiinpanot ja prioriteetit | TC07-001–007 | 7 |
| 09_tiedostot | Tiedostot, kansiot, esikatselu, editori, lataus ja siirto | TC08-001–015, TC08-021–023 | 18 |
| 10_kalenteri | Kalenteri, kalenteriwidget, Timeline-sivu ja -widget | TC09-001–004, TC09-007–016, TC09-018–020 | 17 |
| 11_dashboard_raportit | Dashboardin widgetit ja raportit | TC10-001–006, TC10-009–027 | 25 |
| 12_ai_assistentti | AI Assistantin rajat, vahvistukset, eristys ja käyttöliittymä sekä liitteet ja tiedostojen luku: liitteen validointi, tallennus, latausreitin turvaotsakkeet ja eristys, näkyminen uudelleenlatauksen jälkeen, read_file-työkalu ja keskustelun poisto | TC11-001–011, TC11-017–033 | 28 |
| 13_saavutettavuus | Saavutettavuus, responsiivisuus, näppäimistö ja mobiilivalikko | TC13-001–007, TC13-013, TC13-015 | 9 |
| 14_tehtavataulu | Muokattavan tehtävätaulun sarakkeet: oletussarakkeet, omat sarakkeet, tyhjä taulu, lisäys, muokkaus, poisto, järjestys ja sarakkeen status | TC05-018–034 | 17 |
| 15_asetukset | Settings-sivu: teema, asetusten rajapinta ja validointi, AI-ominaisuudet ja ääni, About, kalenterin ja Filesin tallennetut valinnat, omien tietojen lataus ja poisto, eristys ja datareittien pyyntöraja sekä ilmoitukset: asetukset ja validointi, kellokuvake ja lista, ilmoitusten syntyminen vain kerran, luetuksi merkintä, eristys ja poisto. Lisäksi tiedostojen luvun asetus ja sen esto backendissä sekä AI-liitteet datan latauksessa ja poistossa | TC15-001–022, TC15-029–043, TC15-049–052 | 41 |

Testitapaukset, jotka tehdään käsin tai muilla työkaluilla, ovat testaussuunnitelmassa ja Excel-taulukossa. Ilmoituksista käsin tehdään selaimen lupakysely, Windowsin ilmoitus, pitkän ajastimen ilmoitus, usean välilehden käytös ja selaimen ollessa kiinni ohitettu muistutus (TC15-044–048). AI Assistantista käsin tehdään generoidun kuvan säilyminen ja lataus (TC11-034), PDF-, Office- ja kuvatiedostojen sekä yli 24 kt:n tekstitiedoston luku (TC11-035) ja liitekorttien ulkoasu (TC11-036). Myös Clerkin istuntotunnisteen kellopoikkeaman sietoraja (30 s) testataan käsin, koska palvelimen kelloa ei voi siirtää testeistä.

## Kansiorakenne

```
kreniter-mind-tests/
    resources/
        asetukset.py      lukee asetukset .env-tiedostosta
        yhteiset.robot    kaikkien testijoukkojen yhteiset avainsanat
    tests/
        01_kirjautuminen.robot
        ...
        15_asetukset.robot
    .env                  omat asetukset ja tunnukset (ei Gitissä)
    .env.example          mallipohja .env-tiedostolle
    README.md
```

## Asennus

1. Asenna Python 3.10 tai uudempi ja Node.js.
2. Asenna kirjastot testikansion juuressa:

```
pip install robotframework robotframework-browser robotframework-requests python-dotenv
python -m Browser.entry init
```

## Asetukset (.env)

Kopioi `.env.example` nimelle `.env` ja täytä arvot. Testit pysähtyvät heti, jos jokin pakollinen arvo puuttuu.

| Muuttuja | Kuvaus |
|---|---|
| URL | Frontendin osoite, esim. http://localhost:5173 |
| API | Backendin rajapinnan osoite, esim. http://localhost:5000/api |
| RENDER_API | Renderin backendin osoite. Tarvitaan vain webhook-testissä (TC12-003). Ei pakollinen. |
| TESTITUNNUS | Vakiotestitilin sähköposti (+clerk_test-osoite) |
| TESTISALASANA | Vakiotestitilin salasana. Samaa salasanaa käytetään testien luomille käyttäjille. |
| UUSI_SALASANA | Salasana, johon salasanan vaihtotesti vaihtaa. Keksi itse, vähintään 8 merkkiä. |
| CLERK_TESTIKOODI | Clerkin testikoodi, 424242 |
| TESTISAHKOPOSTI_ETULIITE | Testisähköpostien alku, esim. robotti |
| TESTISAHKOPOSTI_DOMAIN | Testisähköpostien domain, esim. example.com |
| HEADLESS | true = selain piilossa, false = selain näkyvissä |
| SLOWMO | Hidastus sekunteina jokaisen toiminnon välissä, esim. 0.5 |

`.env` ei kuulu versionhallintaan, koska siinä on salasanoja.

## Ennen testejä

1. **Vakiotestitili.** Luo sovellukseen tili `.env`:n tunnuksilla. Sähköpostiosoitteessa pitää olla `+clerk_test`, esim. `robotti+clerk_test@example.com`.
2. **Clerkin kehitysinstanssi.** Kytke pois Bot sign-up protection ja Device Trust (Clerk → Protect → Rules). Tuotannossa ne pidetään päällä.
3. **Testitietokanta.** Paikallisen backendin ja Renderin backendin `MONGODB_URI` osoittaa testitietokantaan.
4. **Pyyntörajat.** Rajoja ei muuteta sovelluksen koodiin. Backend lukee ne käynnistyessään ympäristömuuttujista `RATE_LIMIT_GENERAL_MAX`, `RATE_LIMIT_AI_MAX` ja `RATE_LIMIT_DATA_MAX`. Paikallinen `run-tests.sh` (ei Gitissä) asettaa korotetut yleis- ja AI-rajat itse. Datan lataus- ja poistorajaa (`RATE_LIMIT_DATA_MAX`, oletus 5 tunnissa) ei koroteta: TC15-018 testaa sitä ja ohitetaan, jos raja on yli 20. Testijoukko 15 käyttää datatesteissä aina uutta käyttäjää, joten oletusraja riittää.
5. **Käynnistä frontend ja backend** omalla koneella. `run-tests.sh` käynnistää ne itse. Jos käynnistät backendin ilman skriptiä, anna korotetut rajat käynnistyskomennossa:

```
RATE_LIMIT_GENERAL_MAX=100000 RATE_LIMIT_AI_MAX=100000 npm start
```

6. **Käynnistä Render**, jos ajat testijoukot 01, 02, 03, 12 tai 15. Ne poistavat testikäyttäjiä, ja poisto kulkee Clerkin webhookin kautta Renderin backendille. Tarkista Clerkin hallintapaneelista, että webhook-endpoint on käytössä.
7. **Käynnistä backend uudelleen** ennen koko paketin ajoa, jotta pyyntörajat nollautuvat.

## Testien ajaminen

Kaikki komennot ajetaan testikansion juuresta.

Kaikki testit, myös maksulliset AI-testit (kokonaisraportti):

```
python -m robot --exclude hidas tests
```

Kaikki testit ilman maksullisia AI-testejä:

```
python -m robot --exclude hidas --exclude ai tests
```

Yksi testijoukko:

```
python -m robot tests/05_projektit.robot
```

Pyyntörajatesti (TC03-018) erikseen. Vaatii backendin oletusrajat, joten käynnistä backend ilman `RATE_LIMIT`-muuttujia. Testi lukitsee AI Assistantin testitililtä 15 minuutiksi:

```
python -m robot --include hidas tests/04_injektiot_validointi_api.robot
```

## Tagit

| Tagi | Merkitys |
|---|---|
| selain | Testi käyttää sovellusta selaimessa |
| api | Testi lähettää pyyntöjä suoraan rajapintaan |
| tietoturva | Testi testaa tietoturvaa |
| ai | Testi tekee oikean OpenAI-kutsun ja maksaa |
| hidas | Pyyntörajatesti, ajetaan erikseen backendin oletusrajoilla |
| ilmoitukset | Testi koskee ilmoituksia tai ilmoitusasetuksia (testijoukko 15) |

## Tulokset

Jokaisesta ajosta syntyy testikansion juureen:

- **report.html:** yhteenveto läpimenneistä ja epäonnistuneista testeistä
- **log.html:** jokaisen testin vaiheet ja epäonnistumisen kohdalla kuvakaappaus
- **output.xml:** tulokset koneluettavassa muodossa

Seuraava ajo kirjoittaa tiedostojen päälle. Kun testi löytää virheen, tallenna loki talteen ennen korjausta.

## Testidata ja siivous

- Jokainen ajo käyttää satunnaista etuliitettä (esim. "Robot k3x9pq"), joten testien tiedot erottuvat toisistaan.
- Testit poistavat luomansa tiedot lopuksi. AI-liitteet tallentuvat vain oikean AI-viestin mukana, joten tallennettua liitettä tarvitsevat testit ovat maksullisia (tagi ai). Testijoukko 12 poistaa keskustelut liitteineen ja Files-testitiedostot lopuksi.
- Testijoukot 01, 03, 12 ja 15 luovat väliaikaisia testikäyttäjiä ja poistavat ne lopuksi. Datan poistoa (Settings > Data) ajetaan vain testijoukon 15 omalla testikäyttäjällä, ei koskaan vakiotestitilillä.
- Dashboardin alkuperäinen asettelu palautetaan testijoukkojen 10 ja 11 jälkeen.
- Asetukset ja näkymävalinnat tallentuvat tietokantaan ja säilyvät uudessa selainistunnossa. Niitä muuttavat testit palauttavat oletukset: tumma teema, kaikki AI-ominaisuudet päällä, ääni cedar, ilmoitukset pois päältä, kalenterin kuukausinäkymä ja tyhjä Filesin projektivalinta.
- Ilmoitustestit tuottavat ilmoitukset testijoukon 15 omalle testikäyttäjälle. Vakiotestitilille syntyy vain eristystestin (TC15-040) yksi ilmoitus, joka merkitään luetuksi. Ilmoituksia ei voi poistaa rajapinnasta, vaan sovellus poistaa ne itse 30 päivän jälkeen.
- Tehtävän eräpäivä-ilmoitukset annetaan vasta klo 9.00 alkaen (Helsingin aikaa). Ennen sitä TC15-034 ohitetaan ja TC15-039 testaa vain kalenteri-ilmoituksen.

Jos testi kaatuu kesken, raporttiin tulee varoitus siitä, mitä jäi poistamatta. Poista jäänteet silloin käsin:
- testikäyttäjät (`robotti+clerk_test_...`) Clerkin hallintapaneelista
- "Robot ..."-alkuiset projektit (niiden sarakkeet poistuvat projektin mukana), muistiinpanot, kalenterimerkinnät, Files-tiedostot ja AI-keskustelut sovelluksesta (keskustelun poisto poistaa myös sen liitteet)

## Yleisimmät ongelmat

| Ongelma | Syy ja ratkaisu |
|---|---|
| Testit pysähtyvät heti: "Nämä arvot puuttuvat .env-tiedostosta" | Täytä puuttuvat arvot `.env`:iin. |
| Vastaus 429 | Pyyntöraja täyttyi. Käynnistä backend uudelleen korotetuilla rajoilla (katso Ennen testejä, kohdat 4 ja 5). |
| Testikäyttäjän poisto epäonnistuu | Render on pysähdyksissä tai nukkuu, tai Clerkin webhook-endpoint on poistettu käytöstä. Käynnistä Render ja tarkista endpoint. |
| Kirjautuminen jää "Check your email" -kohtaan | Clerkin Device Trust tai bottisuojaus on päällä kehitysinstanssissa, tai CLERK_TESTIKOODI on väärä. |
| AI-testi epäonnistuu satunnaisesti | AI:n vastaukset vaihtelevat. Aja testi uudelleen. Jos se epäonnistuu toistuvasti, tutki loki. |
| TC03-018 epäonnistuu | Testi ajettiin korotetuilla pyyntörajoilla. Käynnistä backend ilman `RATE_LIMIT`-muuttujia ja aja testi uudelleen. |

## Testauksen jatko

Tämä testipaketti kattaa testauksen ensimmäisen vaiheen eli sovelluksen nykyiset toiminnot. Kun sovelluksen loput toiminnot valmistuvat, testaussuunnitelma päivitetään ja testipakettiin lisätään testit seuraaville:

- **Settings-sivu:** kieli (teema, ilmoitukset, AI-asetukset, omien tietojen lataus ja poisto sekä versiotiedot ovat testijoukossa 15)
- **Vaalea väriteema:** näkymien ja kontrastin tarkistus käsin (TC15-023)
- **Coding AI:** toiminnot, rajat, vahvistukset ja käyttäjien välinen eristys
- **Electron-työpöytäsovellus:** asennus, kirjautuminen, toiminta ja päivitykset

Uudet testit lisätään olemassa olevien testijoukkojen numerosarjojen perään tai omiksi testijoukoikseen (esim. 16_ilmoitukset). Samalla koko nykyinen testipaketti ajetaan uudelleen, jotta voidaan varmistaa, etteivät uudet toiminnot riko aiemmin toiminutta toiminnallisuutta.