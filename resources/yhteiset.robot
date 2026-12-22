*** Settings ***
Documentation    Yhteiset muuttujat ja avainsanat Kreniter Mindin testeille.
...    Testit vaativat käynnissä olevan frontendin ja backendin. Asetukset ja
...    tunnukset luetaan .env-tiedostosta (resources/asetukset.py).
Library    Browser
Library    RequestsLibrary
Library    String
Library    Collections
Variables    asetukset.py


*** Keywords ***
Avaa Selain
    [Documentation]    Käynnistää selaimen. Ajetaan kerran testijoukon alussa.
    ...    Näkyvyys (HEADLESS) ja hidastus (SLOWMO) luetaan .env-tiedostosta.
    New Browser    chromium    headless=${HEADLESS}    slowMo=${SLOWMO}

Avaa Uusi Istunto
    [Documentation]    Avaa puhtaan selainistunnon ilman aiempia kirjautumisia ja lataa
    ...    etusivun. Ajetaan jokaisen testin alussa, jotta testit eivät vaikuta toisiinsa.
    New Context    viewport={'width': 1280, 'height': 900}
    New Page    ${URL}

Sulje Istunto
    [Documentation]    Sulkee testin selainistunnon. Ajetaan jokaisen testin lopussa.
    Close Context

Vahvista Uusi Laite Jos Pyydetaan
    [Documentation]    Clerk pyytää sähköpostikoodin, kun kirjautuminen tulee uudelta
    ...    laitteelta ("Check your email"). Robotin jokainen istunto näyttää uudelta
    ...    laitteelta. Koodi kirjoitetaan vasta, kun Clerk on lähettänyt sen:
    ...    odotetaan "Resend"-lähtölaskentaa ja verkkoliikenteen rauhoittumista.
    ...    Liian aikaisin syötetty koodi hylätään. Verkkoa odotetaan enintään 5 s, koska
    ...    Clerkin bottisuojauksen taustapyynnöt voivat jäädä auki pitkäksi aikaa.
    ...    Testikoodi luetaan .env-tiedostosta,
    ...    ja se toimii vain +clerk_test-osoitteille Clerkin kehitysinstanssissa.
    ${pyydetaan}=    Run Keyword And Return Status
    ...    Wait For Elements State    text=Check your email    visible    timeout=5s
    IF    ${pyydetaan}
        Wait For Elements State    text=/Resend \\(\\d+\\)/    visible    timeout=15s
        Run Keyword And Ignore Error    Wait For Load State    networkidle    timeout=5s
        Keyboard Input    type    ${CLERK_TESTIKOODI}
    END

Kirjaudu Sisaan
    [Documentation]    Avaa Clerkin kirjautumisikkunan etusivun painikkeesta ja kirjautuu.
    ...    Jos Clerk pyytää uuden laitteen vahvistusta, syötetään testikoodi.
    ...    Onnistuminen todetaan Dashboard-otsikosta, joka näkyy vain kirjautuneelle.
    [Arguments]    ${tunnus}=${TESTITUNNUS}    ${salasana}=${TESTISALASANA}
    Click    text=ENTER WORKSPACE
    Fill Text    input[name="identifier"]    ${tunnus}
    Click    .cl-formButtonPrimary
    Fill Text    input[name="password"]    ${salasana}
    Click    .cl-formButtonPrimary
    Vahvista Uusi Laite Jos Pyydetaan
    Wait For Elements State    h1 >> text=Dashboard    visible    timeout=20s

Luo Testisahkoposti
    [Documentation]    Palauttaa satunnaisen Clerkin testisähköpostin. +clerk_test-pääte
    ...    tarkoittaa, ettei sähköpostia lähetetä ja vahvistuskoodi on Clerkin
    ...    testikoodi. Osoitteen alku ja domain luetaan .env-tiedostosta.
    ${loppuosa}=    Generate Random String    8    [LOWER][NUMBERS]
    RETURN    ${TESTISAHKOPOSTI_ETULIITE}+clerk_test_${loppuosa}@${TESTISAHKOPOSTI_DOMAIN}

Rekisteroidy
    [Documentation]    Avaa kirjautumisikkunan, siirtyy rekisteröintiin ja luo tilin.
    ...    Jos Clerk pyytää sähköpostin vahvistusta, syötetään testikoodi.
    [Arguments]    ${sahkoposti}    ${salasana}=${TESTISALASANA}
    Click    text=ENTER WORKSPACE
    Click    .cl-footerActionLink
    Fill Text    input[name="emailAddress"]    ${sahkoposti}
    Fill Text    input[name="password"]    ${salasana}
    Click    .cl-formButtonPrimary
    Vahvista Uusi Laite Jos Pyydetaan
    Wait For Elements State    h1 >> text=Dashboard    visible    timeout=20s

Avaa Kayttajavalikko
    [Documentation]    Avaa Clerkin käyttäjävalikon oikean yläkulman avatarista.
    Click    .cl-userButtonTrigger

Kirjaudu Ulos
    [Documentation]    Kirjautuu ulos käyttäjävalikosta ja odottaa etusivun latautuvan.
    Avaa Kayttajavalikko
    Click    text=Sign out
    Wait For Elements State    text=ENTER WORKSPACE    visible    timeout=15s

Vahvista Salasanalla Jos Pyydetaan
    [Documentation]    Clerk pyytää nykyisen salasanan ennen arkaluonteisia toimintoja,
    ...    kuten tilin poistoa ("Verification required"). Jos salasanakenttä
    ...    ilmestyy, syötetään salasana ja painetaan Continue. Muuten ei tehdä mitään.
    ...    Continue valitaan tekstin perusteella, koska taustalla on samaan aikaan
    ...    toinen samanluokkainen painike. Clerkin varmennusikkuna voi latautua
    ...    hitaasti, joten salasanakenttää odotetaan 15 sekuntia.
    [Arguments]    ${salasana}=${TESTISALASANA}
    ${pyydetaan}=    Run Keyword And Return Status
    ...    Wait For Elements State    input[name="password"]    visible    timeout=15s
    IF    ${pyydetaan}
        Fill Text    input[name="password"]    ${salasana}
        Click    .cl-formButtonPrimary >> text=Continue
    END

Poista Tili Sovelluksesta
    [Documentation]    Poistaa kirjautuneen käyttäjän tilin Clerkin profiilipaneelista
    ...    kuten oikea käyttäjä. Clerk pyytää poiston vahvistuksen jälkeen nykyisen
    ...    salasanan. Clerk lähettää poistosta webhookin backendille, joka poistaa
    ...    käyttäjän tiedot tietokannasta.
    [Arguments]    ${salasana}=${TESTISALASANA}
    Avaa Kayttajavalikko
    Click    text=Manage account
    Click    text=Security
    Click    button >> text=Delete account
    Fill Text    input[name="deleteConfirmation"]    Delete account
    Click    button[data-localization-key="userProfile.deletePage.confirm"]
    Vahvista Salasanalla Jos Pyydetaan    ${salasana}
    Wait For Elements State    text=ENTER WORKSPACE    visible    timeout=20s

Varmista Etta Tili On Poistettu
    [Documentation]    Yrittää kirjautua poistetun tilin sähköpostilla. Clerk ei löydä
    ...    tiliä ja näyttää virheilmoituksen "Couldn't find your account".
    [Arguments]    ${sahkoposti}
    Click    text=ENTER WORKSPACE
    Fill Text    input[name="identifier"]    ${sahkoposti}
    Click    .cl-formButtonPrimary
    Wait For Elements State    .cl-formFieldErrorText    visible    timeout=10s
    Get Text    .cl-formFieldErrorText    contains    Couldn't find your account

Hae Kirjautumistunniste
    [Documentation]    Hakee kirjautuneen käyttäjän tunnisteen (JWT) suoraan Clerkiltä
    ...    selaimen sisältä. Tunniste on lyhytikäinen, joten se haetaan aina juuri ennen
    ...    rajapintakutsua. Vaatii, että selaimessa on kirjautunut käyttäjä. Sivun
    ...    uudelleenlatauksen jälkeen Clerk alustaa istunnon vasta load-tapahtuman
    ...    jälkeen, joten istuntoa odotetaan ensin.
    Wait For Function    () => Boolean(window.Clerk && window.Clerk.session)    timeout=20s
    ${tunniste}=    Evaluate JavaScript    ${None}
    ...    async () => await window.Clerk.session.getToken()
    RETURN    ${tunniste}

Tee Kirjautunut Pyynto
    [Documentation]    Lähettää rajapintaan pyynnön kirjautuneen käyttäjän tunnisteella
    ...    ja palauttaa vastauksen. Tilakoodia ei tarkisteta tässä, vaan testissä.
    [Arguments]    ${metodi}    ${polku}    ${runko}=${None}
    ${tunniste}=    Hae Kirjautumistunniste
    ${otsakkeet}=    Create Dictionary    Authorization=Bearer ${tunniste}
    ${vastaus}=    Run Keyword    ${metodi}    ${API}${polku}
    ...    headers=${otsakkeet}    json=${runko}    expected_status=any
    RETURN    ${vastaus}

Lataa Tiedosto Rajapinnalla
    [Documentation]    Lataa tekstitiedoston rajapinnan kautta aktiivisena käyttäjänä
    ...    ja palauttaa vastauksen. Projekti ja kansio ovat vapaaehtoisia.
    [Arguments]    ${nimi}    ${sisalto}    ${projekti_id}=${None}    ${kansio_id}=${None}
    ${tunniste}=    Hae Kirjautumistunniste
    ${otsakkeet}=    Create Dictionary    Authorization=Bearer ${tunniste}
    ${tiedosto}=    Evaluate    {'file': ($nimi, $sisalto.encode('utf-8'), 'text/plain')}
    ${kentat}=    Create Dictionary
    IF    $projekti_id    Set To Dictionary    ${kentat}    projectId=${projekti_id}
    IF    $kansio_id    Set To Dictionary    ${kentat}    folderId=${kansio_id}
    ${vastaus}=    POST    ${API}/files    headers=${otsakkeet}    files=${tiedosto}
    ...    data=${kentat}    expected_status=any
    RETURN    ${vastaus}

Tee Liite
    [Documentation]    Palauttaa AI-viestin liitteen kuten sovellus sen lähettää: nimi ja
    ...    sisältö base64-data-URL-osoitteena. Sisältö voi olla teksti (UTF-8) tai tavuja.
    ...    MIME-tyyppi on vain osoitteen osa, sillä palvelin päättää tyypin päätteestä.
    [Arguments]    ${nimi}    ${sisalto}    ${mime}=text/plain
    ${liite}=    Evaluate
    ...    {'name': $nimi, 'data': 'data:' + $mime + ';base64,' + base64.b64encode($sisalto if isinstance($sisalto, bytes) else $sisalto.encode('utf-8')).decode('ascii')}
    ...    modules=base64
    RETURN    ${liite}

Tunnisteen Vanhenemisaika
    [Documentation]    Palauttaa kirjautumistunnisteen (JWT) vanhenemisajan sekunteina
    ...    Unix-aikana. Aika luetaan tunnisteen sisällöstä (exp-kenttä).
    [Arguments]    ${tunniste}
    ${vanhenee}=    Evaluate
    ...    json.loads(base64.urlsafe_b64decode($tunniste.split('.')[1] + '=' * (-len($tunniste.split('.')[1]) % 4)))['exp']
    ...    modules=json,base64
    RETURN    ${vanhenee}

Kirjaa Aikaa Rajapinnalla
    [Documentation]    Kirjaa projektille (ja valinnaisesti tehtävälle) tasan 5 minuuttia
    ...    ajastimen kautta. Aikaleimat ovat 2,5 minuuttia nykyhetken kummallakin
    ...    puolella, jotta ne mahtuvat palvelimen toleranssiin. Mahdollinen käynnissä
    ...    oleva ajastin poistetaan ensin ilman kirjausta.
    [Arguments]    ${projekti_id}    ${tehtava_id}=${None}
    Run Keyword And Ignore Error    Tee Kirjautunut Pyynto    DELETE    /active-timer
    ${alku}=    Evaluate    int(time.time() * 1000) - 150000    modules=time
    ${loppu}=    Evaluate    ${alku} + 300000
    ${runko}=    Create Dictionary    projectId=${projekti_id}    now=${alku}
    IF    $tehtava_id    Set To Dictionary    ${runko}    taskId=${tehtava_id}
    ${vastaus}=    Tee Kirjautunut Pyynto    POST    /active-timer/start    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    201
    ${runko}=    Create Dictionary    now=${loppu}
    ${vastaus}=    Tee Kirjautunut Pyynto    POST    /active-timer/stop    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    200

Aikakirjausten Maara
    [Documentation]    Palauttaa, montako aikakirjausta annetulla kentällä (projectId tai
    ...    taskId) on annettu arvo. Kenttä voi olla tunniste tai haettu objekti.
    [Arguments]    ${kentta}    ${arvo}
    ${vastaus}=    Tee Kirjautunut Pyynto    GET    /time-entries
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ${maara}=    Evaluate
    ...    len([m for m in $vastaus.json() if (m[$kentta]['_id'] if isinstance(m.get($kentta), dict) else m.get($kentta)) == $arvo])
    RETURN    ${maara}

Luo Projekti Oletussarakkeilla
    [Documentation]    Luo projektin rajapinnan kautta oletussarakkeilla (To Do, Doing ja
    ...    Done, columns=default) ja palauttaa sen tunnisteen. Ilman sarakkeita projektiin
    ...    ei voi luoda tehtäviä. Lisäkentät (esim. description) lähetetään sellaisenaan.
    [Arguments]    ${nimi}    &{lisakentat}
    ${runko}=    Create Dictionary    name=${nimi}    columns=default    &{lisakentat}
    ${vastaus}=    Tee Kirjautunut Pyynto    POST    /projects    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    201
    ...    msg=Projektin luonti palautti ${vastaus.status_code}: ${vastaus.text}
    RETURN    ${vastaus.json()}[_id]

Hae Taulun Sarakkeet
    [Documentation]    Palauttaa yhden taulun sarakkeet näyttöjärjestyksessä (order-kenttä).
    ...    Projektiton taulu haetaan tyhjällä arvolla (None). Sarakkeet luetaan
    ...    GET /board-columns -vastauksesta, jossa ovat kaikkien taulujen sarakkeet.
    [Arguments]    ${projekti_id}
    ${vastaus}=    Tee Kirjautunut Pyynto    GET    /board-columns
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ${sarakkeet}=    Evaluate
    ...    sorted([s for s in $vastaus.json() if str(s.get('projectId') or '') == str($projekti_id or '')], key=lambda s: s['order'])
    RETURN    ${sarakkeet}

Hae Sarakkeen Tunniste
    [Documentation]    Palauttaa annetun taulun (projektin tai projektittoman, None)
    ...    sarakkeen tunnisteen sarakkeen nimen perusteella.
    [Arguments]    ${projekti_id}    ${nimi}
    ${sarakkeet}=    Hae Taulun Sarakkeet    ${projekti_id}
    ${tunnisteet}=    Evaluate    [s['_id'] for s in $sarakkeet if s['name'] == $nimi]
    Should Not Be Empty    ${tunnisteet}    msg=Taululla ei ole saraketta ${nimi}
    RETURN    ${tunnisteet}[0]

Luo Tehtava Rajapinnalla
    [Documentation]    Luo tehtävän rajapinnan kautta testin esivalmisteluksi ja palauttaa
    ...    sen tunnisteen. Projektiksi tulee testijoukon PROJEKTI_ID, ellei projectId:tä
    ...    anneta lisäkentissä (None = projektiton tehtävä). Tehtävän tila on sarake:
    ...    jos sarake annetaan nimellä (esim. sarake=Done), sen tunniste haetaan
    ...    rajapinnasta, muuten tehtävä menee taulun ensimmäiseen sarakkeeseen.
    [Arguments]    ${otsikko}    ${sarake}=${None}    &{lisakentat}
    ${oletusprojekti}=    Get Variable Value    ${PROJEKTI_ID}    ${None}
    ${runko}=    Create Dictionary    title=${otsikko}    projectId=${oletusprojekti}
    Set To Dictionary    ${runko}    &{lisakentat}
    IF    $sarake is not None
        ${sarake_id}=    Hae Sarakkeen Tunniste    ${runko}[projectId]    ${sarake}
        Set To Dictionary    ${runko}    columnId=${sarake_id}
    END
    ${vastaus}=    Tee Kirjautunut Pyynto    POST    /tasks    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    201
    ...    msg=Tehtävän luonti palautti ${vastaus.status_code}: ${vastaus.text}
    RETURN    ${vastaus.json()}[_id]

Tehtava On Sarakkeessa
    [Documentation]    Tarkistaa rajapinnasta, että tehtävä on annetun taulun nimetyssä
    ...    sarakkeessa (columnId), ja palauttaa tehtävän tiedot päivämäärien tarkistusta
    ...    varten. Tehtävällä ei ole omaa tilakenttää, vaan sarake on sen tila.
    [Arguments]    ${tehtava_id}    ${projekti_id}    ${sarake}
    ${odotettu}=    Hae Sarakkeen Tunniste    ${projekti_id}    ${sarake}
    ${vastaus}=    Tee Kirjautunut Pyynto    GET    /tasks/${tehtava_id}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    Should Be Equal    ${vastaus.json()}[columnId]    ${odotettu}
    ...    msg=Tehtävä ei ole sarakkeessa ${sarake}
    RETURN    ${vastaus.json()}

Palauta Oletusasetukset
    [Documentation]    Palauttaa aktiivisen käyttäjän asetukset oletuksiin: tumma teema,
    ...    kaikki AI Assistantin ominaisuudet päällä, ääni cedar ja ilmoitukset pois
    ...    päältä oletusvalinnoin. Käytetään testien alussa ja lopussa, jotta asetuksia
    ...    muuttava testi ei vaikuta muihin testeihin.
    ${ominaisuudet}=    Create Dictionary    calendar=${True}    timer=${True}    imageGeneration=${True}
    ...    fileReading=${True}
    ${avustaja}=    Create Dictionary    capabilities=${ominaisuudet}    voice=cedar
    ${ai}=    Create Dictionary    assistant=${avustaja}
    ${ulkoasu}=    Create Dictionary    theme=dark
    ${ilmoitukset}=    Ilmoitusten Oletusasetukset
    ${runko}=    Create Dictionary    appearance=${ulkoasu}    ai=${ai}    notifications=${ilmoitukset}
    ${vastaus}=    Tee Kirjautunut Pyynto    PUT    /settings    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ...    msg=Asetusten palautus palautti ${vastaus.status_code}: ${vastaus.text}

Ilmoitusten Oletusasetukset
    [Documentation]    Palauttaa ilmoitusasetusten oletukset sanakirjana: ilmoitukset pois
    ...    päältä, jokainen tyyppi päällä ja oletusvalinnat (eräpäivänä, 15 minuuttia
    ...    ennen alkua ja 2 tunnin jälkeen).
    ${oletukset}=    Evaluate
    ...    {'enabled': False, 'taskDue': {'enabled': True, 'timing': 'sameDay'}, 'eventStart': {'enabled': True, 'leadMinutes': 15}, 'longTimer': {'enabled': True, 'afterHours': 2}}
    RETURN    ${oletukset}

Palauta Ilmoitusasetukset
    [Documentation]    Palauttaa aktiivisen käyttäjän ilmoitusasetukset oletuksiin
    ...    muuttamatta muita asetuksia.
    ${ilmoitukset}=    Ilmoitusten Oletusasetukset
    ${runko}=    Create Dictionary    notifications=${ilmoitukset}
    ${vastaus}=    Tee Kirjautunut Pyynto    PUT    /settings    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ...    msg=Ilmoitusasetusten palautus palautti ${vastaus.status_code}: ${vastaus.text}

Palauta Nakymavalinnat
    [Documentation]    Palauttaa tietokantaan tallennetut näkymävalinnat oletuksiin:
    ...    kalenterin kuukausinäkymä ja Filesin projektivalinta tyhjäksi. Valinnat
    ...    säilyvät uudessa selainistunnossa, joten testien pitää nollata ne itse.
    ${runko}=    Create Dictionary    view=month
    ${vastaus}=    Tee Kirjautunut Pyynto    PUT    /calendar-view    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ${runko}=    Create Dictionary    selectedProjectId=${None}
    ${vastaus}=    Tee Kirjautunut Pyynto    PUT    /files-view    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    200

Poista Projekti Tehtavineen
    [Documentation]    Poistaa projektin tehtävät ja sen jälkeen projektin, jolloin myös
    ...    projektin sarakkeet poistuvat. Tehtävät poimitaan projektin tunnisteen
    ...    perusteella koko tehtävälistasta. Tehtävän poisto poistaa myös sen
    ...    aikakirjaukset. Virheet ohitetaan, koska tätä käytetään siivouksessa.
    [Arguments]    ${projekti_id}
    ${tehtavat}=    Tee Kirjautunut Pyynto    GET    /tasks
    IF    ${tehtavat.status_code} == 200
        ${tunnisteet}=    Evaluate
        ...    [t['_id'] for t in $tehtavat.json() if str(t.get('projectId') or '') == str($projekti_id)]
        FOR    ${tehtava_id}    IN    @{tunnisteet}
            Run Keyword And Ignore Error    Tee Kirjautunut Pyynto    DELETE    /tasks/${tehtava_id}
        END
    END
    Run Keyword And Ignore Error    Tee Kirjautunut Pyynto    DELETE    /projects/${projekti_id}