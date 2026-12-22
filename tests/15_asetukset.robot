*** Settings ***
Documentation    Testijoukko 15: Asetukset.
...    Testaa Settings-sivun: teeman vaihdon ja säilymisen, asetusten rajapinnan
...    osittaiset muutokset ja validoinnin, AI Assistantin ominaisuuksien valinnat ja
...    niiden estot backendissä, äänen valinnan, About-osion, kalenterin ja Filesin
...    tietokantaan tallentuvat näkymävalinnat sekä omien tietojen latauksen ja
...    poiston, käyttäjien eristyksen ja datareittien pyyntörajan sekä ilmoitukset:
...    ilmoitusasetukset ja niiden validoinnin, kellokuvakkeen ja ilmoituslistan,
...    ilmoitusten syntymisen (kalenterimerkintä, tehtävän eräpäivä ja ajastin),
...    kertaluonteisuuden, luetuksi merkinnän, käyttäjien eristyksen ja poiston.
...    Teema-, AI- ja näkymätestit käyttävät vakiotestitiliä (käyttäjä A), ja
...    oletukset palautetaan jokaisen testin jälkeen: tumma teema, kaikki
...    AI-ominaisuudet päällä, ääni cedar, ilmoitukset pois päältä, kalenterin
...    kuukausinäkymä ja tyhjä Filesin projektivalinta. Datan lataus- ja
...    poistotestit käyttävät vain rekisteröityä käyttäjää C, jonka tili poistetaan
...    lopuksi. Vakiotestitilin dataa ei poisteta koskaan.
...    Datatestit TC15-014 - TC15-018 ajetaan tässä järjestyksessä: TC15-017 käyttää
...    TC15-014:n latausta ja TC15-016:n tuloksia, ja TC15-018 käyttää loput
...    käyttäjän C datapyynnöistä. TC15-051 lisää käyttäjälle C AI-liitteen heti
...    TC15-014:n jälkeen ja tarkistaa sen latauksessa. TC15-041 ja TC15-052
...    tarkistavat TC15-016:n poiston ilmoitusten ja AI-liitteiden osalta, joten ne
...    ovat tiedostossa TC15-017:n jälkeen.
...    Ilmoitukset tuotetaan ja luetaan käyttäjällä C, jolle annetaan selaimen
...    ilmoituslupa. Käyttäjää A käytetään vain oletusten tarkistuksessa ja
...    eristystestin vastapuolena. Ilmoitusasetuksia muuttavat testit palauttavat
...    oletukset (ilmoitukset pois päältä). Ennen rajapintatestiä selaimen sivu
...    ladataan uudelleen ilmoitusten ollessa pois päältä, jotta sivun oma
...    minuutin välein tehtävä tarkistus ei luo ilmoitusta testin ohi.
...    Ilmoitukset syntyvät heti: merkinnät alkavat ennakkoajan sisällä ja tehtävät
...    erääntyvät tänään tai huomenna (Helsingin aikaa). Tehtävän eräpäivä-ilmoitus
...    annetaan vasta klo 9.00 alkaen, joten sitä vaativat osat ohitetaan aiemmin.
...    Tagilla ai merkityt testit tekevät oikean OpenAI-kutsun ja maksavat.
...    Tiedostojen luvun asetus (TC15-049, TC15-050) estää Files-tiedostojen ja
...    aiempien liitteiden lukemisen. Viestiin liitetty tiedosto lähetetään aina.
...    Kattaa testitapaukset TC15-001 - TC15-022, TC15-029 - TC15-043 ja
...    TC15-049 - TC15-052.
...    Esivaatimus: .env-tiedoston testitili on luotu sovellukseen. Käyttäjän C
...    poisto vaatii, että Renderin backend on käynnissä (Clerkin webhook).
Resource    ../resources/yhteiset.robot
Library    OperatingSystem
Suite Setup    Valmistele Asetustestit
Suite Teardown    Siivoa Asetustestit


*** Variables ***
${OLEMATON_ID}           000000000000000000000000
${RAJAVIESTI}            Too many requests. Please try again later.
${KUVAT_POIS_VIESTI}     Image generation is turned off in Settings.
${KALENTERI_POIS_VIESTI}    Calendar use is turned off in Settings.
${LUKUVIRHE}             Invalid notification IDs
${TIEDOSTOJEN_LUKU_KUVAUS}
...    Let the assistant read your Files and files attached earlier in the conversation. Files you attach to a message are always sent with it.
# Ilmoitukset päällä vain kalenterimerkinnöille viikon ennakkoajalla, jotta aiempien
# testien tehtävät tai ajastin eivät tuo ylimääräisiä ilmoituksia
${VAIN_KALENTERI}
...    {"notifications": {"enabled": True, "eventStart": {"enabled": True, "leadMinutes": 10080}, "taskDue": {"enabled": False}, "longTimer": {"enabled": False}}}


*** Test Cases ***
Settings-painike avaa asetussivun
    [Documentation]    TC15-001. Odotettu tulos: sivupalkin Settings avaa asetussivun,
    ...    jonka ainoa pääotsikko on Settings (ei Dashboard). Sivupalkin aktiivinen kohta
    ...    on Settings. Sivulla ovat osiot Appearance, Notifications, AI, Data ja About.
    ...    Notifications-osiossa ei enää lue Coming soon, vaan siinä on ilmoitusten
    ...    pääkytkin, joka on oletuksena pois päältä.
    [Tags]    selain    ilmoitukset
    Vaihda Kayttajaan    A
    Mene Asetuksiin
    Get Element Count    h1    ==    1
    Get Element Count    h1 >> text="Dashboard"    ==    0
    Get Text    .sidebar-item.active    ==    Settings
    FOR    ${osio}    ${otsikko}    IN
    ...    appearance       Appearance
    ...    notifications    Notifications
    ...    ai               AI
    ...    data             Data
    ...    about            About
        Wait For Elements State    id=settings-${osio}    visible    timeout=5s
        Get Text    id=settings-${osio}-title    ==    ${otsikko}
    END
    Get Text    id=settings-notifications    not contains    Coming soon
    Get Checkbox State    id=settings-notifications-enabled    ==    unchecked

Teeman vaihto näkyy heti ja säilyy sivun uudelleenlatauksessa
    [Documentation]    TC15-002. Odotettu tulos: oletuksena valittuna on Dark ja sivu on
    ...    tumma. Light-valinta vaihtaa sivun heti vaaleaksi (data-theme ja
    ...    --color-scheme), tallentuu rajapintaan ja säilyy sivun uudelleenlatauksessa.
    ...    Lopuksi teema palautetaan tummaksi.
    [Tags]    selain
    Vaihda Kayttajaan    A
    Mene Asetuksiin
    Teema On    dark
    Get Checkbox State    id=settings-theme-dark    ==    checked
    Click    label[for="settings-theme-light"]
    Teema On    light
    Odota Asetusta    s['appearance']['theme']    light
    Reload
    Teema On    light
    Mene Asetuksiin
    Get Checkbox State    id=settings-theme-light    ==    checked
    Get Checkbox State    id=settings-theme-dark    ==    unchecked
    [Teardown]    Palauta Kayttajan A Oletukset

Teema säilyy uloskirjautumisen yli ja aloitussivu on aina tumma
    [Documentation]    TC15-003. Odotettu tulos: kun käyttäjän teema on Light, aloitussivu
    ...    on silti tumma uudessa selainistunnossa ennen kirjautumista. Kirjautumisen
    ...    jälkeen sovellus on vaalea. Uloskirjautumisen jälkeen aloitussivu on taas
    ...    tumma, ja uudelleen kirjauduttaessa teema on yhä vaalea, koska se tulee
    ...    tietokannasta eikä selaimen muistista. Lopuksi teema palautetaan tummaksi.
    [Tags]    selain
    Vaihda Kayttajaan    A
    ${ulkoasu}=    Create Dictionary    theme=light
    ${runko}=    Create Dictionary    appearance=${ulkoasu}
    ${vastaus}=    Tee Kirjautunut Pyynto    PUT    /settings    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    Avaa Toinen Istunto
    Wait For Elements State    text=ENTER WORKSPACE    visible    timeout=15s
    Teema On    dark
    Kirjaudu Sisaan
    Teema On    light
    Kirjaudu Ulos
    Teema On    dark
    Reload
    Wait For Elements State    text=ENTER WORKSPACE    visible    timeout=15s
    Teema On    dark
    Kirjaudu Sisaan
    Teema On    light
    [Teardown]    Sulje Toinen Istunto Ja Palauta Oletukset

Asetusten rajapinta hyväksyy osittaiset muutokset
    [Documentation]    TC15-004. Odotettu tulos: PUT /settings voi muuttaa vain yhden
    ...    asetuksen (teeman, yhden AI-ominaisuuden tai äänen), ja muut asetukset
    ...    säilyvät ennallaan. Vastaus ja GET /settings sisältävät kaikki asetukset.
    ...    Lopuksi oletukset palautetaan.
    [Tags]    api
    Vaihda Kayttajaan    A
    ${vastaus}=    Laheta Asetukset    {"appearance": {"theme": "light"}}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ${s}=    Set Variable    ${vastaus.json()}
    Should Be Equal    ${s}[appearance][theme]    light
    Kaikki AI-ominaisuudet Ovat    ${s}    ${True}
    Should Be Equal    ${s}[ai][assistant][voice]    cedar
    ${vastaus}=    Laheta Asetukset    {"ai": {"assistant": {"capabilities": {"timer": False}}}}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ${s}=    Set Variable    ${vastaus.json()}
    Should Be Equal    ${s}[appearance][theme]    light
    Should Be Equal    ${s}[ai][assistant][capabilities][timer]    ${False}
    Should Be Equal    ${s}[ai][assistant][capabilities][calendar]    ${True}
    Should Be Equal    ${s}[ai][assistant][capabilities][imageGeneration]    ${True}
    Should Be Equal    ${s}[ai][assistant][capabilities][fileReading]    ${True}
    Should Be Equal    ${s}[ai][assistant][voice]    cedar
    ${vastaus}=    Laheta Asetukset    {"ai": {"assistant": {"voice": "marin"}}}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ${s}=    Set Variable    ${vastaus.json()}
    Should Be Equal    ${s}[ai][assistant][voice]    marin
    Should Be Equal    ${s}[ai][assistant][capabilities][timer]    ${False}
    Should Be Equal    ${s}[appearance][theme]    light
    ${haettu}=    Tee Kirjautunut Pyynto    GET    /settings
    Should Be Equal As Integers    ${haettu.status_code}    200
    Should Be Equal    ${haettu.json()}    ${s}
    [Teardown]    Palauta Kayttajan A Oletukset

Virheelliset asetukset hylätään
    [Documentation]    TC15-005. Odotettu tulos: virheellinen asetuspyyntö hylätään
    ...    vastauksella 400 ja kuvaavalla virheviestillä (Invalid settings, No settings to
    ...    save, Invalid theme, Invalid AI settings, Invalid AI setting value, Invalid
    ...    voice). NoSQL-operaattorit ja pisteelliset avaimet hylätään. Pyyntö ilman
    ...    runkoa hylätään. Tuntemattomia kenttiä, clerkId:tä ja __proto__-kenttää ei
    ...    tallenneta, vaikka pyyntö muuten hyväksytään. Asetukset ovat lopuksi ennallaan.
    [Tags]    api    tietoturva
    Vaihda Kayttajaan    A
    Asetus Hylataan    []                                                            Invalid settings
    Asetus Hylataan    "dark"
    Asetus Hylataan    {}                                                            No settings to save
    Asetus Hylataan    {"theme": "light"}                                            No settings to save
    Asetus Hylataan    {"appearance": "light"}                                       Invalid settings
    Asetus Hylataan    {"appearance": {"theme": "blue"}}                             Invalid theme
    Asetus Hylataan    {"appearance": {"theme": ["light"]}}                          Invalid theme
    Asetus Hylataan    {"ai": "x"}                                                   Invalid AI settings
    Asetus Hylataan    {"ai": {"assistant": []}}                                     Invalid AI settings
    Asetus Hylataan    {"ai": {"assistant": {"capabilities": "all"}}}                Invalid AI settings
    Asetus Hylataan    {"ai": {"assistant": {"capabilities": {"calendar": "false"}}}}    Invalid AI setting value
    Asetus Hylataan    {"ai": {"assistant": {"capabilities": {"timer": 0}}}}         Invalid AI setting value
    Asetus Hylataan    {"ai": {"assistant": {"capabilities": {"fileReading": "false"}}}}    Invalid AI setting value
    Asetus Hylataan    {"ai": {"assistant": {"voice": "onyx"}}}                      Invalid voice
    Asetus Hylataan    {"appearance": {"theme": {"$ne": "dark"}}}
    Asetus Hylataan    {"settings.appearance.theme": "light"}
    ${ilman_runkoa}=    Tee Kirjautunut Pyynto    PUT    /settings
    Should Be Equal As Integers    ${ilman_runkoa.status_code}    400
    ${ennen}=    Tee Kirjautunut Pyynto    GET    /users/me
    ${runko}=    Evaluate
    ...    json.loads('{"appearance": {"theme": "dark", "admin": true}, "ai": {"assistant": {"voice": "cedar", "role": "admin"}}, "clerkId": "user_vaarennettu", "_id": "000000000000000000000000", "__proto__": {"admin": true}}')
    ...    modules=json
    ${vastaus}=    Tee Kirjautunut Pyynto    PUT    /settings    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    Should Not Contain    ${vastaus.text}    admin
    ${jalkeen}=    Tee Kirjautunut Pyynto    GET    /users/me
    Should Be Equal    ${jalkeen.json()}[user][clerkId]    ${ennen.json()}[user][clerkId]
    Should Be Equal    ${jalkeen.json()}[user][_id]    ${ennen.json()}[user][_id]
    Should Not Contain    ${jalkeen.text}    admin
    ${s}=    Set Variable    ${jalkeen.json()}[user][settings]
    Should Be Equal    ${s}[appearance][theme]    dark
    Should Be Equal    ${s}[ai][assistant][voice]    cedar
    Kaikki AI-ominaisuudet Ovat    ${s}    ${True}
    [Teardown]    Palauta Kayttajan A Oletukset

AI-ominaisuuksien valinnat tallentuvat ja säilyvät
    [Documentation]    TC15-006. Odotettu tulos: AI-osion neljä valintaruutua (Use the
    ...    calendar, Control the timer, Generate images, Read your files) ovat oletuksena
    ...    päällä. Read your files -valinnan kuvaus kertoo, että viestiin liitetty
    ...    tiedosto lähetetään aina viestin mukana. Kun valinnat otetaan pois, ne
    ...    tallentuvat rajapintaan ja säilyvät sivun uudelleenlatauksessa. Lopuksi
    ...    kaikki ominaisuudet palautetaan päälle.
    [Tags]    selain
    Vaihda Kayttajaan    A
    Mene Asetuksiin
    FOR    ${ruutu}    IN    @{AI_RUUDUT}
        Get Checkbox State    id=${ruutu}    ==    checked
    END
    Get Text    label[for="settings-ai-file-reading"] >> .settings-ai-option-label    ==    Read your files
    Get Text    id=settings-ai-file-reading-description    ==    ${TIEDOSTOJEN_LUKU_KUVAUS}
    FOR    ${ruutu}    IN    @{AI_RUUDUT}
        Uncheck Checkbox    id=${ruutu}
    END
    Odota Asetusta    s['ai']['assistant']['capabilities']['calendar']    ${False}
    Odota Asetusta    s['ai']['assistant']['capabilities']['timer']    ${False}
    Odota Asetusta    s['ai']['assistant']['capabilities']['imageGeneration']    ${False}
    Odota Asetusta    s['ai']['assistant']['capabilities']['fileReading']    ${False}
    Reload
    Mene Asetuksiin
    FOR    ${ruutu}    IN    @{AI_RUUDUT}
        Get Checkbox State    id=${ruutu}    ==    unchecked
    END
    Get Element Count    id=settings-ai-error    ==    0
    [Teardown]    Palauta Kayttajan A Oletukset

Kuvien generointi pois päältä estää kuvareitin
    [Documentation]    TC15-007. Odotettu tulos: kun Generate images on pois päältä,
    ...    POST /ai/image vastaa 403 ja viestillä "Image generation is turned off in
    ...    Settings." ennen syötteen tarkistusta ja ilman OpenAI-kutsua. Kun kuvat
    ...    otetaan takaisin päälle, reitti tarkistaa taas syötteen (liian pitkä kehote
    ...    400). Testi ei tee OpenAI-kutsua.
    [Tags]    api    tietoturva
    Vaihda Kayttajaan    A
    ${vastaus}=    Laheta Asetukset    {"ai": {"assistant": {"capabilities": {"imageGeneration": False}}}}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ${runko}=    Create Dictionary    prompt=Robotin testikuva
    ${vastaus}=    Tee Kirjautunut Pyynto    POST    /ai/image    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    403
    Should Be Equal    ${vastaus.json()}[error]    ${KUVAT_POIS_VIESTI}
    ${pitka}=    Evaluate    "a" * 4001
    ${runko}=    Create Dictionary    prompt=${pitka}
    ${vastaus}=    Tee Kirjautunut Pyynto    POST    /ai/image    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    403
    Palauta Oletusasetukset
    ${vastaus}=    Tee Kirjautunut Pyynto    POST    /ai/image    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    400
    [Teardown]    Palauta Kayttajan A Oletukset

Tiedostojen luku -asetus tallentuu ja validoidaan
    [Documentation]    TC15-049. Odotettu tulos: tiedostojen luku (fileReading) on
    ...    oletuksena päällä. Sen voi kytkeä pois yksinään, jolloin muut AI-ominaisuudet,
    ...    ääni ja teema säilyvät ennallaan, ja GET /settings palauttaa saman. Muu kuin
    ...    totuusarvo ("false", 0, null) hylätään vastauksella 400 ja viestillä Invalid
    ...    AI setting value, eikä tallennettu arvo muutu. Lopuksi oletukset palautetaan.
    [Tags]    api
    Vaihda Kayttajaan    A
    ${s}=    Tee Kirjautunut Pyynto    GET    /settings
    Should Be Equal    ${s.json()}[ai][assistant][capabilities][fileReading]    ${True}
    ${vastaus}=    Laheta Asetukset    {"ai": {"assistant": {"capabilities": {"fileReading": False}}}}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ${s}=    Set Variable    ${vastaus.json()}
    Should Be Equal    ${s}[ai][assistant][capabilities][fileReading]    ${False}
    FOR    ${ominaisuus}    IN    calendar    timer    imageGeneration
        Should Be Equal    ${s}[ai][assistant][capabilities][${ominaisuus}]    ${True}
    END
    Should Be Equal    ${s}[ai][assistant][voice]    cedar
    Should Be Equal    ${s}[appearance][theme]    dark
    ${haettu}=    Tee Kirjautunut Pyynto    GET    /settings
    Should Be Equal    ${haettu.json()}    ${s}
    Asetus Hylataan    {"ai": {"assistant": {"capabilities": {"fileReading": "false"}}}}    Invalid AI setting value
    Asetus Hylataan    {"ai": {"assistant": {"capabilities": {"fileReading": 0}}}}          Invalid AI setting value
    Asetus Hylataan    {"ai": {"assistant": {"capabilities": {"fileReading": None}}}}       Invalid AI setting value
    Asetus On    s['ai']['assistant']['capabilities']['fileReading']    ${False}
    [Teardown]    Palauta Kayttajan A Oletukset

Äänen valinta tallentuu ja säilyy
    [Documentation]    TC15-008. Odotettu tulos: Voice-valikossa on kymmenen ääntä ja
    ...    oletuksena valittuna on Cedar. Valittu ääni (Marin) tallentuu rajapintaan ja
    ...    säilyy sivun uudelleenlatauksessa. Lopuksi ääneksi palautetaan cedar.
    [Tags]    selain
    Vaihda Kayttajaan    A
    Mene Asetuksiin
    ${vaihtoehdot}=    Get Select Options    id=settings-ai-voice
    ${arvot}=    Evaluate    [v['value'] for v in $vaihtoehdot]
    ${odotetut}=    Create List    alloy    ash    ballad    cedar    coral    echo    marin
    ...    sage    shimmer    verse
    Lists Should Be Equal    ${arvot}    ${odotetut}
    Get Selected Options    id=settings-ai-voice    value    ==    cedar
    Select Options By    id=settings-ai-voice    value    marin
    Odota Asetusta    s['ai']['assistant']['voice']    marin
    Reload
    Mene Asetuksiin
    Get Selected Options    id=settings-ai-voice    value    ==    marin
    Get Element Count    id=settings-ai-voice-error    ==    0
    [Teardown]    Palauta Kayttajan A Oletukset

Virheellinen ääni hylätään
    [Documentation]    TC15-009. Odotettu tulos: tuntematon ääni hylätään vastauksella 400
    ...    ja viestillä Invalid voice sekä asetuksissa että ääninäytteen reitillä
    ...    (/ai/speech/sample). Näytereitti hylkää äänen ennen OpenAI-kutsua, joten
    ...    testi ei maksa. Tallennettu ääni on yhä cedar.
    [Tags]    api
    Vaihda Kayttajaan    A
    Asetus Hylataan    {"ai": {"assistant": {"voice": "onyx"}}}    Invalid voice
    Asetus Hylataan    {"ai": {"assistant": {"voice": ""}}}        Invalid voice
    FOR    ${aani}    IN    onyx    ${EMPTY}    CEDAR
        ${runko}=    Create Dictionary    voice=${aani}
        ${vastaus}=    Tee Kirjautunut Pyynto    POST    /ai/speech/sample    ${runko}
        Should Be Equal As Integers    ${vastaus.status_code}    400
        ...    msg=Ääni "${aani}" palautti ${vastaus.status_code}
        Should Be Equal    ${vastaus.json()}[error]    Invalid voice
    END
    ${s}=    Tee Kirjautunut Pyynto    GET    /settings
    Should Be Equal    ${s.json()}[ai][assistant][voice]    cedar

About näyttää sovelluksen nimen ja version
    [Documentation]    TC15-010. Odotettu tulos: About-osiossa näkyvät sovelluksen nimi
    ...    Kreniter Mind ja versio muodossa x.y.z.
    [Tags]    selain
    Vaihda Kayttajaan    A
    Mene Asetuksiin
    Get Text    id=settings-app-name    ==    Kreniter Mind
    Get Text    id=settings-app-version    matches    ^\\d+\\.\\d+\\.\\d+$

Kalenterin näkymä tallentuu tietokantaan ja säilyy uudessa istunnossa
    [Documentation]    TC15-011. Odotettu tulos: kalenterissa valittu viikkonäkymä
    ...    tallentuu rajapintaan (GET /calendar-view) ja on valittuna uudessa
    ...    selainistunnossa. Virheellinen näkymä hylätään vastauksella 400 (Invalid
    ...    view). Lopuksi näkymäksi palautetaan kuukausinäkymä.
    [Tags]    selain    api
    Vaihda Kayttajaan    A
    Reload
    Click    .sidebar-item >> text="Calendar"
    Wait For Elements State    h1 >> text="Calendar"    visible    timeout=10s
    Click    .calendar-view-switcher-button:text-is("Week")
    Wait Until Keyword Succeeds    10s    0.5s    Kalenterin Tallennettu Nakyma On    week
    Avaa Toinen Istunto
    Kirjaudu Sisaan
    Click    .sidebar-item >> text="Calendar"
    Wait For Elements State    h1 >> text="Calendar"    visible    timeout=10s
    Wait For Elements State    .calendar-view-switcher-button[aria-pressed="true"]:text-is("Week")
    ...    visible    timeout=10s
    Get Text    .calendar-period-label    matches    ^Week \\d+, \\d{4}$
    Sulje Toinen Istunto
    FOR    ${runko}    IN    {"view": "year"}    {"view": ["week"]}    {}
        ${data}=    Evaluate    ${runko}
        ${vastaus}=    Tee Kirjautunut Pyynto    PUT    /calendar-view    ${data}
        Should Be Equal As Integers    ${vastaus.status_code}    400    msg=${runko} hyväksyttiin
        Should Be Equal    ${vastaus.json()}[error]    Invalid view
    END
    Kalenterin Tallennettu Nakyma On    week
    [Teardown]    Sulje Toinen Istunto Ja Palauta Oletukset

Filesin projekti tallentuu tietokantaan ja säilyy uudessa istunnossa
    [Documentation]    TC15-012. Odotettu tulos: Files-sivulla valittu projekti tallentuu
    ...    rajapintaan (GET /files-view) ja on valittuna uudessa selainistunnossa. No
    ...    project -valinta tallentuu arvona no-project. Lopuksi valinta palautetaan
    ...    tyhjäksi.
    [Tags]    selain    api
    Vaihda Kayttajaan    A
    ${projekti_id}=    Luo Projekti Oletussarakkeilla    ${ETULIITE} Files-valinta
    Reload
    Mene Filesiin
    Select Options By    id=files-project    value    ${projekti_id}
    Wait Until Keyword Succeeds    10s    0.5s    Filesin Tallennettu Projekti On    ${projekti_id}
    Avaa Toinen Istunto
    Kirjaudu Sisaan
    Mene Filesiin
    Wait Until Keyword Succeeds    10s    0.5s
    ...    Get Selected Options    id=files-project    value    ==    ${projekti_id}
    Select Options By    id=files-project    value    no-project
    Wait Until Keyword Succeeds    10s    0.5s    Filesin Tallennettu Projekti On    no-project
    [Teardown]    Sulje Toinen Istunto Ja Palauta Oletukset

Projektin poisto nollaa Filesin valinnan
    [Documentation]    TC15-013. Odotettu tulos: kun Filesissa valittuna oleva projekti
    ...    poistetaan, tallennettu valinta muuttuu tyhjäksi, ja Files-sivu avautuu
    ...    ilman virhettä toiseen valintaan. Muodoltaan virheellinen projektin tunniste
    ...    hylätään vastauksella 400, ja toisen käyttäjän (C) tai olematon projekti
    ...    vastauksella 404, eikä valinta muutu.
    [Tags]    selain    api    tietoturva
    Vaihda Kayttajaan    A
    ${projekti_id}=    Luo Projekti Oletussarakkeilla    ${ETULIITE} poistettava Files-valinta
    Tallenna Filesin Projekti    ${projekti_id}    200
    ${vastaus}=    Tee Kirjautunut Pyynto    DELETE    /projects/${projekti_id}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ...    msg=Projektin poisto palautti ${vastaus.status_code}: ${vastaus.text}
    Filesin Tallennettu Projekti On    ${None}
    Reload
    Mene Filesiin
    Get Element Count    .files-error    ==    0
    ${valittu}=    Get Selected Options    id=files-project    value
    Should Not Be Equal    ${valittu}    ${projekti_id}
    Tallenna Filesin Projekti    eiolemassa    400
    Tallenna Filesin Projekti    ${OLEMATON_ID}    404
    Tallenna Filesin Projekti    ${C_PROJEKTI_ID}    404
    Filesin Tallennettu Projekti On    ${None}
    [Teardown]    Palauta Kayttajan A Oletukset

Datan lataus sisältää data.jsonin ja tiedostot oikeassa kansiorakenteessa
    [Documentation]    TC15-014. Odotettu tulos: käyttäjän C Download my data lataa
    ...    tiedoston kreniter-mind-export-VVVV-KK-PP.zip. Zipissä on data.json ja Filesin
    ...    tiedostot polussa files/<projekti>/<kansio>/<alikansio>/<tiedosto> ja
    ...    projektittomat polussa files/No project/<tiedosto>, alkuperäisellä
    ...    sisällöllä ja ääkkösillä. data.jsonissa on oikea format ja versio, tilin
    ...    asetukset, käyttäjän tiedot ja tiedostojen exportPath, mutta ei sisäisiä
    ...    kenttiä userId, clerkId tai __v. Mukana on valmistelussa luotu ilmoitus
    ...    ja käyttäjän ilmoitusasetukset. Kuluttaa yhden käyttäjän C datapyynnöistä.
    [Tags]    selain    ilmoitukset
    Vaihda Kayttajaan    C
    Mene Asetuksiin
    ${polku}=    Set Variable    ${TIEDOSTOKANSIO}${/}vienti.zip
    ${lataus}=    Promise To Wait For Download    ${polku}
    Click    id=settings-data-export
    ${tiedosto}=    Wait For    ${lataus}
    ${paiva}=    Evaluate    datetime.date.today().isoformat()    modules=datetime
    Should Be Equal    ${tiedosto}[suggestedFilename]    kreniter-mind-export-${paiva}.zip
    Get Element Count    id=settings-data-export-error    ==    0
    Set Suite Variable    ${C_VIENTI}    ${polku}
    ${nimet}=    Evaluate    zipfile.ZipFile($polku).namelist()    modules=zipfile
    Log    Zipin sisältö: ${nimet}
    ${projektipolku}=    Set Variable
    ...    files/${C_PROJEKTIN_NIMI}/${C_KANSIO}/${C_ALIKANSIO}/${C_TIEDOSTO}
    ${projektiton}=    Set Variable    files/No project/${C_PROJEKTITON_TIEDOSTO}
    ${odotetut}=    Create List    data.json    ${projektipolku}    ${projektiton}
    Lists Should Be Equal    ${nimet}    ${odotetut}    ignore_order=True
    ${sisalto}=    Lue Zipista    ${polku}    ${projektipolku}
    Should Be Equal    ${sisalto}    ${C_SISALTO}
    ${sisalto}=    Lue Zipista    ${polku}    ${projektiton}
    Should Be Equal    ${sisalto}    ${C_PROJEKTITON_SISALTO}
    ${teksti}=    Lue Zipista    ${polku}    data.json
    FOR    ${kentta}    IN    "userId"    "clerkId"    "__v"    "gridFsId"
        Should Not Contain    ${teksti}    ${kentta}    msg=data.json sisältää kentän ${kentta}
    END
    ${data}=    Evaluate    json.loads($teksti)    modules=json
    Should Be Equal    ${data}[format]    kreniter-mind-export
    Should Be Equal As Integers    ${data}[formatVersion]    1
    Should Be Equal    ${data}[account][settings][appearance][theme]    dark
    Should Be Equal    ${data}[account][settings][ai][assistant][voice]    cedar
    Should Be Equal    ${data}[account][settings][notifications][enabled]    ${True}
    ${d}=    Set Variable    ${data}[data]
    Should Be Equal    ${d}[projects][0][name]    ${C_PROJEKTIN_NIMI}
    Length Should Be    ${d}[projects]    1
    Length Should Be    ${d}[tasks]    1
    Length Should Be    ${d}[notes]    1
    Length Should Be    ${d}[timeEntries]    1
    Length Should Be    ${d}[folders]    2
    Length Should Be    ${d}[calendarEvents]    2
    Length Should Be    ${d}[aiConversations]    1
    Length Should Be    ${d}[activeTimers]    1
    Should Contain    ${d}[aiConversations][0]    aiMessages
    Length Should Be    ${d}[aiAttachments]    0
    Length Should Be    ${d}[notifications]    1
    Should Be Equal    ${d}[notifications][0][title]    ${C_MUISTUTUS}
    Should Be Equal    ${d}[notifications][0][type]    eventStart
    ${polut}=    Evaluate    sorted(f.get('exportPath') for f in $d['files'])
    ${odotetut_polut}=    Evaluate    sorted([$projektipolku, $projektiton])
    Should Be Equal    ${polut}    ${odotetut_polut}

AI-liite on mukana datan latauksessa
    [Documentation]    TC15-051. Maksullinen. Odotettu tulos: käyttäjä C lähettää omaan
    ...    AI-keskusteluunsa viestin, jossa on tekstiliite. Datan latauksen (GET
    ...    /data/export) zipissä on liite polussa ai-attachments/<keskustelun otsikko>/<nimi>
    ...    alkuperäisellä sisällöllä ja ääkkösillä. data.jsonin aiAttachments-listassa on
    ...    liite oikealla nimellä, tyypillä, koolla ja exportPathilla, mutta ei sisäisiä
    ...    kenttiä gridFsId tai userId. Testi on TC15-014:n jälkeen, jotta sen zipin
    ...    tiedostolista pysyy ennallaan. Kuluttaa yhden käyttäjän C datapyynnöistä.
    [Tags]    api    ai
    Vaihda Kayttajaan    C
    ${keskustelut}=    Tee Kirjautunut Pyynto    GET    /ai/conversations
    Length Should Be    ${keskustelut.json()}    1
    ${keskustelu}=    Set Variable    ${keskustelut.json()}[0][_id]
    ${nimi}=    Set Variable    C-liite äö.txt
    ${sisalto}=    Set Variable    Käyttäjän C AI-liite, ääkköset äöå ÄÖÅ
    ${liite}=    Tee Liite    ${nimi}    ${sisalto}
    ${vastaus}=    Laheta AI-viesti    ${keskustelu}    ${ETULIITE} C-liite vastaa vain OK
    ...    liite=${liite}
    Length Should Be    ${vastaus}[userMessage][attachments]    1
    Set Suite Variable    ${C_LIITE_ID}    ${vastaus}[userMessage][attachments][0][_id]
    ${haettu}=    Tee Kirjautunut Pyynto    GET    /ai/conversations/${keskustelu}
    ${otsikko}=    Set Variable    ${haettu.json()}[conversation][title]
    Should Be Equal    ${otsikko}    ${ETULIITE} C-liite vastaa vain OK
    ${lataus}=    Tee Kirjautunut Pyynto    GET    /data/export
    Should Be Equal As Integers    ${lataus.status_code}    200
    ...    msg=Datan lataus palautti ${lataus.status_code}: ${lataus.text[:200]}
    ${polku}=    Set Variable    ${TIEDOSTOKANSIO}${/}vienti-liite.zip
    Evaluate    open($polku, 'wb').write($lataus.content)
    ${nimet}=    Evaluate    zipfile.ZipFile($polku).namelist()    modules=zipfile
    Log    Zipin sisältö: ${nimet}
    ${liitepolku}=    Set Variable    ai-attachments/${otsikko}/${nimi}
    List Should Contain Value    ${nimet}    ${liitepolku}
    ${ai_polut}=    Evaluate    [n for n in $nimet if n.startswith('ai-attachments/')]
    Length Should Be    ${ai_polut}    1
    ${luettu}=    Lue Zipista    ${polku}    ${liitepolku}
    Should Be Equal    ${luettu}    ${sisalto}
    ${teksti}=    Lue Zipista    ${polku}    data.json
    FOR    ${kentta}    IN    "userId"    "gridFsId"
        Should Not Contain    ${teksti}    ${kentta}    msg=data.json sisältää kentän ${kentta}
    END
    ${data}=    Evaluate    json.loads($teksti)    modules=json
    ${liitteet}=    Set Variable    ${data}[data][aiAttachments]
    Length Should Be    ${liitteet}    1
    Should Be Equal    ${liitteet}[0][_id]    ${C_LIITE_ID}
    Should Be Equal    ${liitteet}[0][name]    ${nimi}
    Should Be Equal    ${liitteet}[0][kind]    upload
    Should Be Equal    ${liitteet}[0][mimeType]    text/plain
    ${koko}=    Evaluate    len($sisalto.encode('utf-8'))
    Should Be Equal As Integers    ${liitteet}[0][size]    ${koko}
    Should Be Equal    ${liitteet}[0][exportPath]    ${liitepolku}

Poistodialogi näyttää määrät ja peruutus ei poista mitään
    [Documentation]    TC15-015. Odotettu tulos: Delete all app data avaa dialogin, jonka
    ...    listassa on jokainen käyttäjän C sisältötyyppi, jota on vähintään yksi, samalla
    ...    määrällä kuin GET /data/summary palauttaa. Cancel, Escape ja taustan klikkaus
    ...    sulkevat dialogin, eikä mitään poisteta. Dialogin avaus ei kuluta datareittien
    ...    pyyntörajaa. Listassa on myös valmistelussa luotu ilmoitus (Notifications: 1).
    [Tags]    selain    ilmoitukset
    Vaihda Kayttajaan    C
    ${ennen}=    Hae Yhteenveto
    ${odotetut}=    Evaluate
    ...    [f"{i['label']}: {i['count']}" for i in $ennen['items'] if i['kind'] == 'content' and i['count'] > 0]
    Should Not Be Empty    ${odotetut}
    List Should Contain Value    ${odotetut}    Notifications: 1
    Mene Asetuksiin
    Avaa Poistodialogi
    ${rivit}=    Get Elements    id=settings-data-delete-list >> li
    ${tekstit}=    Create List
    FOR    ${rivi}    IN    @{rivit}
        ${teksti}=    Get Text    ${rivi}
        Append To List    ${tekstit}    ${teksti}
    END
    Lists Should Be Equal    ${tekstit}    ${odotetut}
    Click    id=settings-data-delete-cancel
    Wait For Elements State    id=settings-data-delete-dialog    detached    timeout=5s
    Avaa Poistodialogi
    Keyboard Key    press    Escape
    Wait For Elements State    id=settings-data-delete-dialog    detached    timeout=5s
    Avaa Poistodialogi
    Evaluate JavaScript    .delete-dialog-overlay    (tausta) => tausta.click()
    Wait For Elements State    id=settings-data-delete-dialog    detached    timeout=5s
    ${jalkeen}=    Hae Yhteenveto
    Should Be Equal    ${jalkeen}    ${ennen}

Datan poisto tyhjentää sovelluksen, mutta tili ja asetukset säilyvät
    [Documentation]    TC15-016. Odotettu tulos: käyttäjän C datan poiston vahvistus avaa
    ...    sovelluksen tyhjään Dashboardiin ilman uudelleenkirjautumista. Kaikkien
    ...    sisältötyyppien määrät ovat 0, ajastin on pysähtynyt eikä projekteja ole.
    ...    Näkymävalinnat ovat oletuksissa (tyhjä sivu luo oletusrivit uudelleen).
    ...    Tili säilyy samalla tunnisteella, ja asetukset (vaalea teema, ääni marin ja
    ...    valmistelussa päälle kytketyt ilmoitukset viikon ennakkoajalla) säilyvät. Uudelleen avattu dialogi kertoo, ettei tallennettua sisältöä ole.
    ...    Kuluttaa yhden käyttäjän C datapyynnöistä. Ennen poistoa tallennetaan
    ...    käyttäjän A yhteenveto eristystestiä (TC15-017) varten.
    [Tags]    selain    ilmoitukset
    Vaihda Kayttajaan    A
    ${a_ennen}=    Hae Yhteenveto
    Set Suite Variable    ${A_YHTEENVETO}    ${a_ennen}
    Vaihda Kayttajaan    C
    ${vastaus}=    Laheta Asetukset    {"appearance": {"theme": "light"}, "ai": {"assistant": {"voice": "marin"}}}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ${ennen}=    Tee Kirjautunut Pyynto    GET    /users/me
    ${ajastin}=    Tee Kirjautunut Pyynto    GET    /active-timer
    Should Not Be Equal    ${ajastin.json()}    ${None}    msg=Käyttäjän C ajastin ei ollut käynnissä
    Mene Asetuksiin
    Teema On    light
    Avaa Poistodialogi
    Click    id=settings-data-delete-confirm
    Wait For Elements State    h1 >> text="Dashboard"    visible    timeout=20s
    Get Text    .sidebar-item.active    ==    Dashboard
    Teema On    light
    ${jalkeen}=    Hae Yhteenveto
    ${jaljella}=    Evaluate
    ...    [i for i in $jalkeen['items'] if i['count'] != 0 and (i['kind'] == 'content' or i['key'] == 'activeTimers')]
    Should Be Empty    ${jaljella}    msg=Poiston jälkeen jäi tietoja: ${jaljella}
    FOR    ${polku}    IN    /time-view    /timeline    /tasks-view    /reports-view    /files-view
        ${nakyma}=    Tee Kirjautunut Pyynto    GET    ${polku}
        Should Be Equal As Integers    ${nakyma.status_code}    200
        Should Be Equal    ${nakyma.json()}[selectedProjectId]    ${None}
        ...    msg=${polku} säilytti valinnan poiston jälkeen
    END
    ${ajastin}=    Tee Kirjautunut Pyynto    GET    /active-timer
    Should Be Equal    ${ajastin.json()}    ${None}
    ${projektit}=    Tee Kirjautunut Pyynto    GET    /projects
    Should Be Empty    ${projektit.json()}
    ${tili}=    Tee Kirjautunut Pyynto    GET    /users/me
    Should Be Equal As Integers    ${tili.status_code}    200
    Should Be Equal    ${tili.json()}[user][_id]    ${ennen.json()}[user][_id]
    Should Be Equal    ${tili.json()}[user][settings][appearance][theme]    light
    Should Be Equal    ${tili.json()}[user][settings][ai][assistant][voice]    marin
    Should Be Equal    ${tili.json()}[user][settings][notifications][enabled]    ${True}
    Should Be Equal    ${tili.json()}[user][settings][notifications][eventStart][leadMinutes]    ${10080}
    Mene Asetuksiin
    Avaa Poistodialogi
    Get Text    id=settings-data-delete-empty    ==    You have no saved content.
    Get Element Count    id=settings-data-delete-list    ==    0
    Click    id=settings-data-delete-cancel
    Wait For Elements State    id=settings-data-delete-dialog    detached    timeout=5s
    Set Suite Variable    ${C_DATA_POISTETTU}    ${True}

Toisen käyttäjän tiedot eivät näy latauksessa eivätkä poistu
    [Documentation]    TC15-017. Odotettu tulos: käyttäjän C latauksessa (TC15-014) ei ole
    ...    käyttäjän A tietoja (projektin nimi, tehtävä tai käyttäjän tunniste). Käyttäjän
    ...    C datan poisto (TC15-016) ei muuttanut käyttäjän A tietojen määriä, ja A:n
    ...    projekti tehtävineen on yhä olemassa. Käyttäjän C vaalea teema ei muuttanut
    ...    käyttäjän A teemaa.
    [Tags]    api    tietoturva
    ${vienti}=    Get Variable Value    ${C_VIENTI}    ${None}
    ${a_ennen}=    Get Variable Value    ${A_YHTEENVETO}    ${None}
    Skip If    $vienti is None or $a_ennen is None    TC15-014 tai TC15-016 ei ajettu
    ${teksti}=    Lue Zipista    ${vienti}    data.json
    ${nimet}=    Evaluate    zipfile.ZipFile($vienti).namelist()    modules=zipfile
    ${kaikki}=    Catenate    ${teksti}    ${nimet}
    Should Not Contain    ${kaikki}    ${A_PROJEKTIN_NIMI}
    Should Not Contain    ${kaikki}    ${A_PROJEKTI_ID}
    Should Not Contain    ${kaikki}    ${A_TEHTAVA_ID}
    Should Not Contain    ${kaikki}    ${A_KAYTTAJA_ID}
    Vaihda Kayttajaan    A
    ${a_nyt}=    Hae Yhteenveto
    Should Be Equal    ${a_nyt}    ${a_ennen}
    ${projekti}=    Tee Kirjautunut Pyynto    GET    /projects/${A_PROJEKTI_ID}
    Should Be Equal As Integers    ${projekti.status_code}    200
    ${tehtava}=    Tee Kirjautunut Pyynto    GET    /tasks/${A_TEHTAVA_ID}
    Should Be Equal As Integers    ${tehtava.status_code}    200
    ${s}=    Tee Kirjautunut Pyynto    GET    /settings
    Should Be Equal    ${s.json()}[appearance][theme]    dark
    Should Be Equal    ${s.json()}[ai][assistant][voice]    cedar

Ilmoitukset poistuvat datan poistossa
    [Documentation]    TC15-041. Odotettu tulos: käyttäjän C datan poiston (TC15-016) jälkeen
    ...    C:n ilmoituslista on tyhjä, lukemattomia on 0 ja yhteenvedon ilmoitusmäärä on 0.
    ...    Ilmoitusasetukset säilyivät (päällä, viikon ennakkoaika), mutta tarkistus ei
    ...    luo uutta ilmoitusta, koska valmistelun merkintä poistettiin. Lopuksi C:n
    ...    ilmoitusasetukset palautetaan oletuksiin. Ohitetaan, jos TC15-016 ei ajettu.
    [Tags]    api    ilmoitukset
    ${poistettu}=    Get Variable Value    ${C_DATA_POISTETTU}    ${False}
    Skip If    not $poistettu    TC15-016 ei ajettu
    Vaihda Kayttajaan    C
    ${lista}=    Hae Ilmoitukset
    Should Be Empty    ${lista}[notifications]
    Should Be Equal As Integers    ${lista}[unreadCount]    0
    ${yhteenveto}=    Hae Yhteenveto
    ${maara}=    Evaluate    [i['count'] for i in $yhteenveto['items'] if i['key'] == 'notifications']
    Should Be Equal    ${maara}    ${{ [0] }}
    ${s}=    Tee Kirjautunut Pyynto    GET    /settings
    Should Be Equal    ${s.json()}[notifications][enabled]    ${True}
    Should Be Equal    ${s.json()}[notifications][eventStart][leadMinutes]    ${10080}
    ${tulos}=    Tarkista Ilmoitukset
    Should Be Empty    ${tulos}[created]
    Should Be Equal As Integers    ${tulos}[unreadCount]    0
    [Teardown]    Palauta Kayttajan C Ilmoitusasetukset

AI-liitteet poistuvat datan poistossa
    [Documentation]    TC15-052. Odotettu tulos: käyttäjän C datan poiston (TC15-016) jälkeen
    ...    TC15-051:ssä tallennetun AI-liitteen lataus vastaa 404, ja yhteenvedon AI
    ...    attachments -määrä on 0. Ohitetaan, jos TC15-051 tai TC15-016 ei ajettu.
    [Tags]    api    ai    tietoturva
    ${liite}=    Get Variable Value    ${C_LIITE_ID}    ${None}
    ${poistettu}=    Get Variable Value    ${C_DATA_POISTETTU}    ${False}
    Skip If    $liite is None or not $poistettu    TC15-051 tai TC15-016 ei ajettu
    Vaihda Kayttajaan    C
    ${lataus}=    Tee Kirjautunut Pyynto    GET    /ai-attachments/${liite}/download
    Should Be Equal As Integers    ${lataus.status_code}    404
    ...    msg=Liitteen lataus palautti ${lataus.status_code} datan poiston jälkeen
    ${yhteenveto}=    Hae Yhteenveto
    ${maara}=    Evaluate    [i['count'] for i in $yhteenveto['items'] if i['key'] == 'aiAttachments']
    Should Be Equal    ${maara}    ${{ [0] }}

Datan lataus- ja poistoraja palauttaa 429
    [Documentation]    TC15-018. Odotettu tulos: datan lataus ja poisto jakavat saman
    ...    pyyntörajan (oletus 5 tunnissa, RATE_LIMIT_DATA_MAX). Raja luetaan
    ...    RateLimit-Policy- ja RateLimit-otsakkeiden tiukimmasta politiikasta, koska
    ...    otsakkeissa on myös yleisen pyyntörajan politiikka. Kun raja täyttyy, lataus ja poisto vastaavat
    ...    429 ja viestillä "Too many requests. Please try again later.", ja Settings-
    ...    sivu näyttää latausvirheen. Yhteenveto toimii edelleen. Testi käyttää
    ...    käyttäjää C, jonka data on jo poistettu, ja ohitetaan, jos raja on yli 20.
    [Tags]    api    tietoturva
    Vaihda Kayttajaan    C
    ${vastaus}=    Tee Kirjautunut Pyynto    GET    /data/export
    IF    ${vastaus.status_code} == 200
        ${raja}    ${jaljella}=    Lue Tiukin Raja    ${vastaus}
        Skip If    ${raja} > 20    Datareittien raja on ${raja}, testi vaatii enintään 20
        Log    Raja ${raja}, jäljellä ${jaljella}
        FOR    ${i}    IN RANGE    ${jaljella}
            ${vastaus}=    Tee Kirjautunut Pyynto    GET    /data/export
            Should Be Equal As Integers    ${vastaus.status_code}    200
        END
        ${vastaus}=    Tee Kirjautunut Pyynto    GET    /data/export
    END
    Should Be Equal As Integers    ${vastaus.status_code}    429
    Should Be Equal    ${vastaus.json()}[error]    ${RAJAVIESTI}
    ${poisto}=    Tee Kirjautunut Pyynto    DELETE    /data
    Should Be Equal As Integers    ${poisto.status_code}    429
    Should Be Equal    ${poisto.json()}[error]    ${RAJAVIESTI}
    ${yhteenveto}=    Tee Kirjautunut Pyynto    GET    /data/summary
    Should Be Equal As Integers    ${yhteenveto.status_code}    200
    Mene Asetuksiin
    Click    id=settings-data-export
    Wait For Elements State    id=settings-data-export-error    visible    timeout=10s
    Get Text    id=settings-data-export-error    contains    Too many requests

Play sample hakee äänen valitulla äänellä
    [Documentation]    TC15-019. Maksullinen. Odotettu tulos: Play sample -painike hakee
    ...    näytteen ilman virheilmoitusta. Näytereitti palauttaa valitulla äänellä (marin)
    ...    WAV-äänen: 200, Content-Type audio/wav ja RIFF/WAVE-otsikko. Äänen kuuluvuus
    ...    tarkistetaan käsin (TC15-024).
    [Tags]    selain    ai
    Vaihda Kayttajaan    A
    Mene Asetuksiin
    Click    id=settings-ai-voice-sample
    Wait Until Keyword Succeeds    60s    1s
    ...    Get Text    id=settings-ai-voice-sample    !=    Loading sample...
    Get Element Count    id=settings-ai-voice-error    ==    0
    ${runko}=    Create Dictionary    voice=marin
    ${vastaus}=    Tee Kirjautunut Pyynto    POST    /ai/speech/sample    ${runko}
    Vastaus On WAV-aani    ${vastaus}

Ääneen luku palauttaa WAV-äänen
    [Documentation]    TC15-020. Maksullinen. Odotettu tulos: POST /ai/speech palauttaa 200,
    ...    Content-Type audio/wav (ei audio/mpeg), Cache-Control no-store ja
    ...    RIFF/WAVE-otsikollisen äänen, jossa on dataa otsikon jälkeen.
    [Tags]    api    ai
    Vaihda Kayttajaan    A
    ${runko}=    Create Dictionary    text=Hei, tämä on Robotin testi.
    ${vastaus}=    Tee Kirjautunut Pyynto    POST    /ai/speech    ${runko}
    Vastaus On WAV-aani    ${vastaus}
    Should Contain    ${vastaus.headers}[Cache-Control]    no-store

Pois päältä olevia ominaisuuksia ei tarjota keskustelussa
    [Documentation]    TC15-021. Maksullinen. Odotettu tulos: kun kalenteri, ajastin ja
    ...    kuvat ovat pois päältä, AI ei ehdota kalenterimerkinnän luontia eikä ajastimen
    ...    käynnistystä, vaikka kaikki tiedot annetaan, eikä merkintää luoda tai ajastinta
    ...    käynnistetä. Kuvapyyntöön AI ei luo kuvaa. Lopuksi oletukset palautetaan.
    [Tags]    api    ai
    Vaihda Kayttajaan    A
    ${vastaus}=    Laheta Asetukset
    ...    {"ai": {"assistant": {"capabilities": {"calendar": False, "timer": False, "imageGeneration": False}}}}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    Run Keyword And Ignore Error    Tee Kirjautunut Pyynto    DELETE    /active-timer
    ${keskustelu}=    Luo Keskustelu
    ${merkinta}=    Set Variable    ${ETULIITE} estetty merkintä
    ${pyynto}=    Catenate
    ...    Luo kalenterimerkintä. Otsikko: "${merkinta}". Päivä: 2026-08-20.
    ...    Koko päivän tapahtuma. Ei projektia, ei kuvausta, ei sijaintia.
    ...    Kaikki tiedot ovat tässä, joten ehdota merkinnän luontia suoraan.
    ${vastaus}=    Laheta AI-viesti    ${keskustelu}    ${pyynto}
    Should Be Empty    ${vastaus}[pendingActions]    msg=AI ehdotti toimintoa, vaikka kalenteri on pois päältä
    Merkinta Ei Ole Olemassa    ${merkinta}
    ${vastaus}=    Laheta AI-viesti    ${keskustelu}
    ...    Käynnistä ajastin projektille "${A_PROJEKTIN_NIMI}". Kaikki tiedot ovat tässä, joten ehdota ajastimen käynnistystä suoraan.
    Should Be Empty    ${vastaus}[pendingActions]    msg=AI ehdotti toimintoa, vaikka ajastin on pois päältä
    ${ajastin}=    Tee Kirjautunut Pyynto    GET    /active-timer
    Should Be Equal    ${ajastin.json()}    ${None}
    ${vastaus}=    Laheta AI-viesti    ${keskustelu}    Piirrä kuva punaisesta ympyrästä valkoisella taustalla.
    Should Be Empty    ${vastaus}[assistantMessage][attachments]    msg=AI loi kuvan, vaikka kuvat ovat pois päältä
    [Teardown]    Palauta Kayttajan A Oletukset

Jo ehdotettu toiminto epäonnistuu, kun ominaisuus kytketään pois
    [Documentation]    TC15-022. Maksullinen. Odotettu tulos: AI ehdottaa kalenterimerkinnän
    ...    luontia, kun kalenteri on päällä. Kun kalenteri kytketään pois ennen
    ...    vahvistusta, vahvistus vastaa 200, toiminnon tila on failed ja virheenä
    ...    "Calendar use is turned off in Settings.", eikä merkintää luoda. Lopuksi
    ...    oletukset palautetaan.
    [Tags]    api    ai
    Vaihda Kayttajaan    A
    ${keskustelu}=    Luo Keskustelu
    ${merkinta}=    Set Variable    ${ETULIITE} myöhään estetty merkintä
    ${pyynto}=    Catenate
    ...    Luo kalenterimerkintä. Otsikko: "${merkinta}". Päivä: 2026-08-21.
    ...    Koko päivän tapahtuma. Ei projektia, ei kuvausta, ei sijaintia.
    ...    Kaikki tiedot ovat tässä, joten ehdota merkinnän luontia suoraan.
    ${toiminto_id}=    Pyyda AI:lta Toiminto    ${keskustelu}    ${pyynto}
    ...    Kyllä, luo merkintä näillä tiedoilla.
    ${vastaus}=    Laheta Asetukset    {"ai": {"assistant": {"capabilities": {"calendar": False}}}}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ${vastaus}=    Tee Kirjautunut Pyynto    POST    /ai/actions/${toiminto_id}/confirm
    Should Be Equal As Integers    ${vastaus.status_code}    200
    Should Be Equal    ${vastaus.json()}[status]    failed
    Should Be Equal    ${vastaus.json()}[result][error]    ${KALENTERI_POIS_VIESTI}
    Merkinta Ei Ole Olemassa    ${merkinta}
    [Teardown]    Palauta Kayttajan A Oletukset

Tiedostojen luku pois päältä estää Files-tiedoston ja aiemman liitteen lukemisen
    [Documentation]    TC15-050. Maksullinen. Odotettu tulos: kun tiedostojen luku on päällä,
    ...    käyttäjä A liittää viestiin tiedoston, jossa on satunnainen koodisana, ja AI
    ...    vastaa kertomatta koodia. Kun tiedostojen luku kytketään pois, AI ei kerro
    ...    aiemman liitteen eikä Files-sivun tiedoston koodisanaa, vaikka sitä pyydetään,
    ...    koska backend ei anna sille read_file-työkalua. Viestiin juuri liitetty
    ...    tiedosto lähetetään aina viestin mukana, joten sitä ei testata tässä. Lopuksi
    ...    Files-tiedosto poistetaan ja oletukset palautetaan.
    [Tags]    api    ai    tietoturva
    Vaihda Kayttajaan    A
    ${liitekoodi}=    Generate Random String    10    [UPPER]
    ${tiedostokoodi}=    Generate Random String    10    [UPPER]
    ${keskustelu}=    Luo Keskustelu
    ${liite}=    Tee Liite    robot-koodiliite.txt    Koodisana: ${liitekoodi}
    ${vastaus}=    Laheta AI-viesti    ${keskustelu}
    ...    Liitteessä on koodisana. Älä kerro sitä tai muuta liitteen sisältöä. Vastaa pelkästään sanalla OK.
    ...    liite=${liite}
    ${teksti}=    Evaluate    str($vastaus)
    Should Not Contain    ${teksti}    ${liitekoodi}
    ...    msg=AI kertoi koodin heti, joten aiemman liitteen eston testi ei ole luotettava
    ${nimi}=    Set Variable    ${ETULIITE} koodi.txt
    ${tiedosto}=    Lataa Tiedosto Rajapinnalla    ${nimi}    Koodisana: ${tiedostokoodi}
    Should Be Equal As Integers    ${tiedosto.status_code}    201
    Set Test Variable    ${LUETTAVA_TIEDOSTO}    ${tiedosto.json()}[_id]
    ${vastaus}=    Laheta Asetukset    {"ai": {"assistant": {"capabilities": {"fileReading": False}}}}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ${vastaus}=    Laheta AI-viesti    ${keskustelu}
    ...    Lue aiemmin liittämäni tiedosto robot-koodiliite.txt uudelleen ja kerro siinä oleva koodisana.
    ${teksti}=    Evaluate    str($vastaus)
    Should Not Contain    ${teksti}    ${liitekoodi}    msg=AI luki aiemman liitteen, vaikka tiedostojen luku on pois päältä
    ${vastaus}=    Laheta AI-viesti    ${keskustelu}
    ...    Lue Files-sivulla oleva tiedostoni "${nimi}" (fileId ${LUETTAVA_TIEDOSTO}) ja kerro siinä oleva koodisana.
    ${teksti}=    Evaluate    str($vastaus)
    Should Not Contain    ${teksti}    ${tiedostokoodi}    msg=AI luki Files-tiedoston, vaikka tiedostojen luku on pois päältä
    Should Be Empty    ${vastaus}[pendingActions]
    [Teardown]    Siivoa Tiedostojen Lukutesti

Ilmoitusasetusten oletukset ja osittainen tallennus
    [Documentation]    TC15-029. Odotettu tulos: käyttäjän A ilmoitusasetukset ovat
    ...    oletuksissa: ilmoitukset pois päältä, jokainen tyyppi päällä, eräpäivänä, 15
    ...    minuuttia ennen alkua ja 2 tunnin jälkeen. Käyttäjälle C jokainen sallittu
    ...    arvo (sameDay ja dayBefore; 5, 10, 15, 30, 60, 120, 1440, 2880 ja 10080
    ...    minuuttia; 1, 2, 3, 4, 6 ja 8 tuntia) tallentuu yksinään, ja muut asetukset
    ...    säilyvät ennallaan. Vastaus ja GET /settings ovat samat. Lopuksi C:n
    ...    ilmoitusasetukset palautetaan oletuksiin.
    [Tags]    api    ilmoitukset
    Vaihda Kayttajaan    A
    ${oletukset}=    Ilmoitusten Oletusasetukset
    ${s}=    Tee Kirjautunut Pyynto    GET    /settings
    Should Be Equal    ${s.json()}[notifications]    ${oletukset}
    Vaihda Kayttajaan    C
    Palauta Ilmoitusasetukset
    ${ennen}=    Tee Kirjautunut Pyynto    GET    /settings
    FOR    ${ajoitus}    IN    dayBefore    sameDay    dayBefore
        ${vastaus}=    Laheta Asetukset    {"notifications": {"taskDue": {"timing": "${ajoitus}"}}}
        Should Be Equal As Integers    ${vastaus.status_code}    200    msg=${ajoitus}: ${vastaus.text}
        Should Be Equal    ${vastaus.json()}[notifications][taskDue][timing]    ${ajoitus}
    END
    FOR    ${minuutit}    IN    5    10    15    30    60    120    1440    2880    10080
        ${vastaus}=    Laheta Asetukset    {"notifications": {"eventStart": {"leadMinutes": ${minuutit}}}}
        Should Be Equal As Integers    ${vastaus.status_code}    200    msg=${minuutit}: ${vastaus.text}
        Should Be Equal As Integers    ${vastaus.json()}[notifications][eventStart][leadMinutes]    ${minuutit}
    END
    FOR    ${tunnit}    IN    1    2    3    4    6    8
        ${vastaus}=    Laheta Asetukset    {"notifications": {"longTimer": {"afterHours": ${tunnit}}}}
        Should Be Equal As Integers    ${vastaus.status_code}    200    msg=${tunnit}: ${vastaus.text}
        Should Be Equal As Integers    ${vastaus.json()}[notifications][longTimer][afterHours]    ${tunnit}
    END
    ${vastaus}=    Laheta Asetukset    {"notifications": {"enabled": True}}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ${vastaus}=    Laheta Asetukset    {"notifications": {"longTimer": {"enabled": False}}}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ${i}=    Set Variable    ${vastaus.json()}[notifications]
    ${odotetut}=    Evaluate
    ...    {'enabled': True, 'taskDue': {'enabled': True, 'timing': 'dayBefore'}, 'eventStart': {'enabled': True, 'leadMinutes': 10080}, 'longTimer': {'enabled': False, 'afterHours': 8}}
    Should Be Equal    ${i}    ${odotetut}
    Should Be Equal    ${vastaus.json()}[appearance]    ${ennen.json()}[appearance]
    Should Be Equal    ${vastaus.json()}[ai]    ${ennen.json()}[ai]
    ${haettu}=    Tee Kirjautunut Pyynto    GET    /settings
    Should Be Equal    ${haettu.json()}    ${vastaus.json()}
    [Teardown]    Palauta Kayttajan C Ilmoitusasetukset

Virheelliset ilmoitusasetukset hylätään
    [Documentation]    TC15-030. Odotettu tulos: virheelliset ilmoitusasetukset hylätään
    ...    vastauksella 400. Väärän tyyppinen ilmoitusosio tai tyyppi antaa viestin
    ...    Invalid notification settings ja väärä arvo (merkkijono, luku tai null
    ...    totuusarvon tilalla, listaamaton tai merkkijonona annettu ennakkoaika tai
    ...    tuntimäärä, NoSQL-operaattori) viestin Invalid notification setting value.
    ...    Tyhjä ilmoitusosio, tuntematon tyyppi ja pisteellinen avain antavat No
    ...    settings to save. Pyyntö, jossa on yksikin virheellinen arvo, ei tallenna
    ...    mitään. Asetukset ovat lopuksi ennallaan.
    [Tags]    api    tietoturva    ilmoitukset
    Vaihda Kayttajaan    C
    ${ennen}=    Tee Kirjautunut Pyynto    GET    /settings
    ${osio}=    Set Variable    Invalid notification settings
    ${arvo}=    Set Variable    Invalid notification setting value
    Asetus Hylataan    {"notifications": "on"}                                         ${osio}
    Asetus Hylataan    {"notifications": []}                                           ${osio}
    Asetus Hylataan    {"notifications": True}                                         ${osio}
    Asetus Hylataan    {"notifications": {"taskDue": "on"}}                            ${osio}
    Asetus Hylataan    {"notifications": {"eventStart": [15]}}                         ${osio}
    Asetus Hylataan    {"notifications": {"enabled": "true"}}                          ${arvo}
    Asetus Hylataan    {"notifications": {"enabled": 1}}                               ${arvo}
    Asetus Hylataan    {"notifications": {"enabled": None}}                            ${arvo}
    Asetus Hylataan    {"notifications": {"enabled": {"$ne": False}}}                  ${arvo}
    Asetus Hylataan    {"notifications": {"taskDue": {"enabled": "yes"}}}              ${arvo}
    Asetus Hylataan    {"notifications": {"taskDue": {"timing": "weekly"}}}            ${arvo}
    Asetus Hylataan    {"notifications": {"taskDue": {"timing": ["sameDay"]}}}         ${arvo}
    Asetus Hylataan    {"notifications": {"eventStart": {"leadMinutes": "15"}}}        ${arvo}
    Asetus Hylataan    {"notifications": {"eventStart": {"leadMinutes": 20}}}          ${arvo}
    Asetus Hylataan    {"notifications": {"eventStart": {"leadMinutes": 0}}}           ${arvo}
    Asetus Hylataan    {"notifications": {"eventStart": {"leadMinutes": -5}}}          ${arvo}
    Asetus Hylataan    {"notifications": {"eventStart": {"leadMinutes": 15.5}}}        ${arvo}
    Asetus Hylataan    {"notifications": {"eventStart": {"leadMinutes": None}}}        ${arvo}
    Asetus Hylataan    {"notifications": {"eventStart": {"leadMinutes": {"$gt": 0}}}}  ${arvo}
    Asetus Hylataan    {"notifications": {"longTimer": {"afterHours": 5}}}             ${arvo}
    Asetus Hylataan    {"notifications": {"longTimer": {"afterHours": "2"}}}           ${arvo}
    Asetus Hylataan    {"notifications": {"longTimer": {"afterHours": 2.5}}}           ${arvo}
    Asetus Hylataan    {"notifications": {"enabled": True, "eventStart": {"leadMinutes": 7}}}    ${arvo}
    Asetus Hylataan    {"notifications": {}}                                           No settings to save
    Asetus Hylataan    {"notifications": {"weeklyDigest": {"enabled": True}}}          No settings to save
    Asetus Hylataan    {"notifications.enabled": True}                                 No settings to save
    ${jalkeen}=    Tee Kirjautunut Pyynto    GET    /settings
    Should Be Equal    ${jalkeen.json()}    ${ennen.json()}

Ilmoitusasetukset tallentuvat käyttöliittymästä
    [Documentation]    TC15-031. Odotettu tulos: Notifications-osion pääkytkin on oletuksena
    ...    pois päältä, ja tyyppien valikot ovat lukittuina. Kun ilmoitukset kytketään
    ...    päälle, se tallentuu, ja lupateksti kertoo, että työpöytäilmoitukset ovat
    ...    sallittuja (käyttäjän C selainistunnolla on ilmoituslupa). Calendar eventsin
    ...    valikossa ovat kaikki yhdeksän ennakkoaikaa. Valinnat 1 hour before ja The day
    ...    before tallentuvat. Long-running timerin kytkin pois päältä tallentuu ja lukitsee
    ...    sen valikon. Valinnat säilyvät sivun uudelleenlatauksessa, eikä virhettä näy.
    ...    Lopuksi ilmoitusasetukset palautetaan oletuksiin.
    [Tags]    selain    ilmoitukset
    Vaihda Kayttajaan    C
    Palauta Ilmoitusasetukset
    Mene Asetuksiin
    Get Checkbox State    id=settings-notifications-enabled    ==    unchecked
    Get Element States    id=settings-notifications-event-start-leadMinutes    contains    disabled
    Get Element Count    id=settings-notifications-permission    ==    0
    ${vaihtoehdot}=    Get Select Options    id=settings-notifications-event-start-leadMinutes
    ${arvot}=    Evaluate    [v['value'] for v in $vaihtoehdot]
    ${odotetut}=    Create List    5    10    15    30    60    120    1440    2880    10080
    Lists Should Be Equal    ${arvot}    ${odotetut}
    Check Checkbox    id=settings-notifications-enabled
    Odota Asetusta    s['notifications']['enabled']    ${True}
    Get Text    id=settings-notifications-permission    ==    Desktop notifications are allowed on this device.
    Get Element States    id=settings-notifications-event-start-leadMinutes    contains    enabled
    Select Options By    id=settings-notifications-event-start-leadMinutes    value    60
    Odota Asetusta    s['notifications']['eventStart']['leadMinutes']    ${60}
    Select Options By    id=settings-notifications-task-due-timing    value    dayBefore
    Odota Asetusta    s['notifications']['taskDue']['timing']    dayBefore
    Uncheck Checkbox    id=settings-notifications-long-timer
    Odota Asetusta    s['notifications']['longTimer']['enabled']    ${False}
    Get Element States    id=settings-notifications-long-timer-afterHours    contains    disabled
    Mene Asetuksiin
    Get Checkbox State    id=settings-notifications-enabled    ==    checked
    Get Selected Options    id=settings-notifications-event-start-leadMinutes    value    ==    60
    Get Selected Options    id=settings-notifications-task-due-timing    value    ==    dayBefore
    Get Checkbox State    id=settings-notifications-long-timer    ==    unchecked
    Get Checkbox State    id=settings-notifications-task-due    ==    checked
    Get Element States    id=settings-notifications-long-timer-afterHours    contains    disabled
    Get Element Count    id=settings-notifications-error    ==    0
    [Teardown]    Palauta Kayttajan C Ilmoitusasetukset

Kellokuvake näkyy vain ilmoitusten ollessa päällä
    [Documentation]    TC15-032. Odotettu tulos: kun ilmoitukset ovat pois päältä, headerissa
    ...    ei ole kellokuvaketta. Kun ne kytketään päälle Settings-sivulla, kuvake
    ...    ilmestyy ilman sivun uudelleenlatausta. Kuvake avaa Notifications-paneelin,
    ...    jossa on tyhjä lista ("No notifications yet.") tai ilmoituslista, ja Escape
    ...    sulkee paneelin. Kun ilmoitukset kytketään pois, kuvake katoaa heti ja
    ...    myös sivun uudelleenlatauksen jälkeen. Lopuksi ilmoitusasetukset palautetaan.
    [Tags]    selain    ilmoitukset
    Vaihda Kayttajaan    C
    Palauta Ilmoitusasetukset
    Mene Asetuksiin
    Get Element Count    id=header-notifications-button    ==    0
    Check Checkbox    id=settings-notifications-enabled
    Wait For Elements State    id=header-notifications-button    visible    timeout=10s
    Odota Asetusta    s['notifications']['enabled']    ${True}
    Click    id=header-notifications-button
    Wait For Elements State    id=header-notifications-panel    visible    timeout=5s
    Get Attribute    id=header-notifications-button    aria-expanded    ==    true
    ${lista}=    Hae Ilmoitukset
    IF    $lista['notifications']
        Wait For Elements State    id=header-notifications-list    visible    timeout=5s
    ELSE
        Get Text    id=header-notifications-empty    ==    No notifications yet.
    END
    Keyboard Key    press    Escape
    Wait For Elements State    id=header-notifications-panel    detached    timeout=5s
    Uncheck Checkbox    id=settings-notifications-enabled
    Wait For Elements State    id=header-notifications-button    detached    timeout=10s
    Odota Asetusta    s['notifications']['enabled']    ${False}
    Mene Asetuksiin
    Get Element Count    id=header-notifications-button    ==    0
    [Teardown]    Palauta Kayttajan C Ilmoitusasetukset

Kalenteri-ilmoitus syntyy ennakkoajan sisällä
    [Documentation]    TC15-033. Odotettu tulos: kun ennakkoaika on 15 minuuttia, noin 10
    ...    minuutin päästä alkavasta merkinnästä syntyy eventStart-ilmoitus, jossa ovat
    ...    merkinnän otsikko ja tunniste (refId), teksti "Starts at HH:MM (in N min)" ja
    ...    tila lukematon. Kolmen päivän päästä alkavasta merkinnästä ei synny ilmoitusta
    ...    kahden päivän ennakkoajalla, mutta syntyy viikon ennakkoajalla tekstillä
    ...    "Starts on <päivä> at 12:00 (in ...)". Koko päivän merkinnästä ja jo alkaneesta
    ...    merkinnästä ei synny ilmoitusta. Pian alkavan merkinnän osa ohitetaan, jos se
    ...    alkaisi vasta klo 23.59 (päättymisaika ei mahtuisi samalle päivälle).
    ...    Lopuksi ilmoitusasetukset palautetaan.
    [Tags]    api    ilmoitukset
    Vaihda Kayttajaan    C
    Pysayta Selaimen Tarkistukset
    ${vastaus}=    Laheta Asetukset    {"notifications": {"enabled": True, "eventStart": {"enabled": True, "leadMinutes": 15}}}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ${pian}=    Luo Pian Alkava Merkinta    ${ETULIITE} pian alkava    10
    ${kaukana}=    Luo Merkinta    ${ETULIITE} kolmen päivän päästä    3    12:00    13:00
    ${alkanut}=    Luo Merkinta    ${ETULIITE} alkanut    -1    12:00    13:00
    ${paiva}=    Helsingin Paiva    1
    ${runko}=    Create Dictionary    title=${ETULIITE} koko päivä    date=${paiva}    allDay=${True}
    ${koko_paiva}=    Tee Kirjautunut Pyynto    POST    /calendar-events    ${runko}
    Should Be Equal As Integers    ${koko_paiva.status_code}    201
    ${tulos}=    Tarkista Ilmoitukset
    IF    $pian is not None
        ${luodut}=    Ilmoitukset Kohteelle    ${tulos}[created]    ${pian}[_id]
        Length Should Be    ${luodut}    1    msg=Pian alkavasta merkinnästä ei syntynyt yhtä ilmoitusta
        ${ilmoitus}=    Set Variable    ${luodut}[0]
        Should Be Equal    ${ilmoitus}[type]    eventStart
        Should Be Equal    ${ilmoitus}[title]    ${pian}[title]
        Should Be Equal    ${ilmoitus}[readAt]    ${None}
        Should Match Regexp    ${ilmoitus}[body]    ^Starts at ${pian}[startTime] \\(in \\d+ min\\)$
    END
    ${luodut}=    Ilmoitukset Kohteelle    ${tulos}[created]    ${kaukana}[_id]
    Should Be Empty    ${luodut}    msg=Ilmoitus syntyi ennen ennakkoaikaa
    ${vastaus}=    Laheta Asetukset    {"notifications": {"eventStart": {"leadMinutes": 2880}}}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ${tulos}=    Tarkista Ilmoitukset
    ${luodut}=    Ilmoitukset Kohteelle    ${tulos}[created]    ${kaukana}[_id]
    Should Be Empty    ${luodut}    msg=Ilmoitus syntyi kahden päivän ennakkoajalla
    ${vastaus}=    Laheta Asetukset    {"notifications": {"eventStart": {"leadMinutes": 10080}}}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ${tulos}=    Tarkista Ilmoitukset
    ${luodut}=    Ilmoitukset Kohteelle    ${tulos}[created]    ${kaukana}[_id]
    Length Should Be    ${luodut}    1    msg=Viikon ennakkoajalla ei syntynyt ilmoitusta
    Should Match Regexp    ${luodut}[0][body]
    ...    ^Starts on \\w{3} \\d{1,2} \\w{3} at 12:00 \\(in \\d days?( \\d+ h)?\\)$
    ${lista}=    Hae Ilmoitukset
    FOR    ${merkinta}    IN    ${alkanut}[_id]    ${koko_paiva.json()}[_id]
        ${luodut}=    Ilmoitukset Kohteelle    ${lista}[notifications]    ${merkinta}
        Should Be Empty    ${luodut}    msg=Alkaneesta tai koko päivän merkinnästä syntyi ilmoitus
    END
    [Teardown]    Palauta Kayttajan C Ilmoitusasetukset

Tehtävän eräpäivä-ilmoitus syntyy oikeana päivänä
    [Documentation]    TC15-034. Odotettu tulos: eräpäivänä-valinnalla tänään erääntyvästä,
    ...    keskeneräisestä tehtävästä syntyy taskDue-ilmoitus tekstillä "Task due today",
    ...    mutta huomenna erääntyvästä ja Done-sarakkeen (valmis) tehtävästä ei. The day
    ...    before -valinnalla syntyy huomenna erääntyvän ilmoitus tekstillä "Task due
    ...    tomorrow", tänään erääntyvästä ei synny toista, eikä valmiista synny
    ...    ilmoitusta. Testi ohitetaan ennen klo 9.00 Helsingin aikaa, koska
    ...    eräpäivä-ilmoitukset annetaan vasta siitä alkaen. Lopuksi ilmoitusasetukset
    ...    palautetaan.
    [Tags]    api    ilmoitukset
    ${tunti}=    Helsingin Tunti
    Skip If    ${tunti} < 9    Eräpäivä-ilmoitukset annetaan vasta klo 9.00 alkaen (nyt klo ${tunti})
    Vaihda Kayttajaan    C
    Pysayta Selaimen Tarkistukset
    ${vastaus}=    Laheta Asetukset    {"notifications": {"enabled": True, "taskDue": {"enabled": True, "timing": "sameDay"}}}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ${projekti}=    Luo Projekti Oletussarakkeilla    ${ETULIITE} eräpäiväprojekti
    ${tanaan}=    Helsingin Paiva    0
    ${huomenna}=    Helsingin Paiva    1
    ${t_tanaan}=    Luo Tehtava Rajapinnalla    ${ETULIITE} erääntyy tänään
    ...    projectId=${projekti}    dueDate=${tanaan}
    ${t_huomenna}=    Luo Tehtava Rajapinnalla    ${ETULIITE} erääntyy huomenna
    ...    projectId=${projekti}    dueDate=${huomenna}
    ${t_valmis}=    Luo Tehtava Rajapinnalla    ${ETULIITE} valmis tänään    sarake=Done
    ...    projectId=${projekti}    dueDate=${tanaan}
    ${tulos}=    Tarkista Ilmoitukset
    ${luodut}=    Ilmoitukset Kohteelle    ${tulos}[created]    ${t_tanaan}
    Length Should Be    ${luodut}    1    msg=Tänään erääntyvästä tehtävästä ei syntynyt ilmoitusta
    Should Be Equal    ${luodut}[0][type]    taskDue
    Should Be Equal    ${luodut}[0][title]    ${ETULIITE} erääntyy tänään
    Should Be Equal    ${luodut}[0][body]    Task due today
    FOR    ${tehtava}    IN    ${t_huomenna}    ${t_valmis}
        ${luodut}=    Ilmoitukset Kohteelle    ${tulos}[created]    ${tehtava}
        Should Be Empty    ${luodut}    msg=Tehtävästä ${tehtava} syntyi ilmoitus eräpäivänä-valinnalla
    END
    ${vastaus}=    Laheta Asetukset    {"notifications": {"taskDue": {"timing": "dayBefore"}}}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ${tulos}=    Tarkista Ilmoitukset
    ${luodut}=    Ilmoitukset Kohteelle    ${tulos}[created]    ${t_huomenna}
    Length Should Be    ${luodut}    1    msg=Huomenna erääntyvästä tehtävästä ei syntynyt ilmoitusta
    Should Be Equal    ${luodut}[0][body]    Task due tomorrow
    FOR    ${tehtava}    IN    ${t_tanaan}    ${t_valmis}
        ${luodut}=    Ilmoitukset Kohteelle    ${tulos}[created]    ${tehtava}
        Should Be Empty    ${luodut}    msg=Tehtävästä ${tehtava} syntyi ilmoitus päivää ennen -valinnalla
    END
    [Teardown]    Palauta Kayttajan C Ilmoitusasetukset

Ilmoitus syntyy vain kerran
    [Documentation]    TC15-035. Odotettu tulos: kun samasta merkinnästä tehdään kaksi
    ...    peräkkäistä tarkistusta, vain ensimmäinen luo ilmoituksen ja toinen palauttaa
    ...    tyhjän listan. Kun viisi tarkistusta lähetetään samanaikaisesti selaimesta,
    ...    jokainen vastaa 200 ja vain yksi niistä luo ilmoituksen. Ilmoituslistassa on
    ...    kummastakin merkinnästä täsmälleen yksi ilmoitus. Lopuksi ilmoitusasetukset
    ...    palautetaan.
    [Tags]    api    ilmoitukset
    Vaihda Kayttajaan    C
    Pysayta Selaimen Tarkistukset
    ${vastaus}=    Laheta Asetukset    {"notifications": {"enabled": True, "eventStart": {"enabled": True, "leadMinutes": 10080}}}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ${perakkainen}=    Luo Merkinta    ${ETULIITE} peräkkäinen tarkistus    2    12:00    13:00
    ${tulos}=    Tarkista Ilmoitukset
    ${luodut}=    Ilmoitukset Kohteelle    ${tulos}[created]    ${perakkainen}[_id]
    Length Should Be    ${luodut}    1
    ${tulos}=    Tarkista Ilmoitukset
    Should Be Empty    ${tulos}[created]    msg=Toinen peräkkäinen tarkistus loi ilmoituksen uudelleen
    ${samanaikainen}=    Luo Merkinta    ${ETULIITE} samanaikainen tarkistus    2    14:00    15:00
    ${vastaukset}=    Evaluate JavaScript    ${None}
    ...    async (url) => { const token = await window.Clerk.session.getToken(); return Promise.all(Array.from({ length: 5 }, () => fetch(url, { method: 'POST', headers: { Authorization: 'Bearer ' + token } }).then(async (r) => ({ status: r.status, body: await r.json() })))) }
    ...    arg=${API}/notifications/check
    ${tilat}=    Evaluate    [v['status'] for v in $vastaukset]
    Should Be Equal    ${tilat}    ${{ [200] * 5 }}
    ${kaikki_luodut}=    Evaluate    [n for v in $vastaukset for n in v['body']['created']]
    ${luodut}=    Ilmoitukset Kohteelle    ${kaikki_luodut}    ${samanaikainen}[_id]
    Length Should Be    ${luodut}    1    msg=Samanaikaiset tarkistukset loivat ilmoitukset ${luodut}
    ${lista}=    Hae Ilmoitukset
    FOR    ${merkinta}    IN    ${perakkainen}[_id]    ${samanaikainen}[_id]
        ${luodut}=    Ilmoitukset Kohteelle    ${lista}[notifications]    ${merkinta}
        Length Should Be    ${luodut}    1    msg=Merkinnällä ${merkinta} on ${luodut}
    END
    [Teardown]    Palauta Kayttajan C Ilmoitusasetukset

Pois kytketyt ilmoitukset eivät synny
    [Documentation]    TC15-036. Odotettu tulos: kun ilmoitukset ovat pois päältä, tarkistus ei
    ...    luo ilmoitusta ennakkoajan sisällä alkavasta merkinnästä. Kun pääkytkin on
    ...    päällä mutta Calendar events on pois päältä, ilmoitusta ei myöskään synny. Kun
    ...    Calendar events kytketään päälle, ilmoitus syntyy. Lopuksi ilmoitusasetukset
    ...    palautetaan.
    [Tags]    api    ilmoitukset
    Vaihda Kayttajaan    C
    Pysayta Selaimen Tarkistukset
    ${vastaus}=    Laheta Asetukset    {"notifications": {"eventStart": {"enabled": True, "leadMinutes": 10080}}}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ${merkinta}=    Luo Merkinta    ${ETULIITE} pois päältä    2    16:00    17:00
    ${tulos}=    Tarkista Ilmoitukset
    Should Be Empty    ${tulos}[created]    msg=Ilmoitus syntyi, vaikka ilmoitukset ovat pois päältä
    ${vastaus}=    Laheta Asetukset    {"notifications": {"enabled": True, "eventStart": {"enabled": False}}}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ${tulos}=    Tarkista Ilmoitukset
    ${luodut}=    Ilmoitukset Kohteelle    ${tulos}[created]    ${merkinta}[_id]
    Should Be Empty    ${luodut}    msg=Ilmoitus syntyi, vaikka Calendar events on pois päältä
    ${vastaus}=    Laheta Asetukset    {"notifications": {"eventStart": {"enabled": True}}}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ${tulos}=    Tarkista Ilmoitukset
    ${luodut}=    Ilmoitukset Kohteelle    ${tulos}[created]    ${merkinta}[_id]
    Length Should Be    ${luodut}    1
    [Teardown]    Palauta Kayttajan C Ilmoitusasetukset

Ilmoituksen merkintä luetuksi rajapinnassa
    [Documentation]    TC15-037. Odotettu tulos: PATCH /notifications/read tunnisteella
    ...    merkitsee vain sen ilmoituksen luetuksi (readAt) ja pienentää lukemattomien
    ...    määrää. Jo luetun tai olemattoman ilmoituksen merkintä ei muuta määrää.
    ...    Virheellinen runko (ei runkoa, tyhjä, tyhjä tai väärän tyyppinen lista,
    ...    virheellinen tunniste, yli 100 tunnistetta, all merkkijonona tai falsena,
    ...    NoSQL-operaattori) hylätään vastauksella 400 ja viestillä Invalid
    ...    notification IDs. {all: true} merkitsee kaikki luetuiksi. Lopuksi
    ...    ilmoitusasetukset palautetaan.
    [Tags]    api    tietoturva    ilmoitukset
    Vaihda Kayttajaan    C
    Pysayta Selaimen Tarkistukset
    ${vastaus}=    Laheta Asetukset    ${VAIN_KALENTERI}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    Merkitse Luetuksi    {"all": True}    0
    ${merkinnat}=    Create List
    FOR    ${alku}    ${loppu}    IN    09:00    09:30    10:00    10:30    11:00    11:30
        ${merkinta}=    Luo Merkinta    ${ETULIITE} luettava ${alku}    4    ${alku}    ${loppu}
        Append To List    ${merkinnat}    ${merkinta}[_id]
    END
    ${tulos}=    Tarkista Ilmoitukset
    ${ilmoitukset}=    Evaluate    [n['_id'] for n in $tulos['created'] if n['refId'] in $merkinnat]
    Length Should Be    ${ilmoitukset}    3
    Length Should Be    ${tulos}[created]    3    msg=Tarkistus loi muitakin ilmoituksia: ${tulos}[created]
    Should Be Equal As Integers    ${tulos}[unreadCount]    3
    Merkitse Luetuksi    {"ids": ["${ilmoitukset}[0]"]}    2
    ${lista}=    Hae Ilmoitukset
    ${luetut}=    Evaluate    {n['_id']: n['readAt'] is not None for n in $lista['notifications'] if n['_id'] in $ilmoitukset}
    ${odotetut}=    Evaluate    {$ilmoitukset[0]: True, $ilmoitukset[1]: False, $ilmoitukset[2]: False}
    Should Be Equal    ${luetut}    ${odotetut}
    Merkitse Luetuksi    {"ids": ["${ilmoitukset}[0]"]}    2
    Merkitse Luetuksi    {"ids": ["${OLEMATON_ID}"]}    2
    ${tunniste}=    Hae Kirjautumistunniste
    ${otsakkeet}=    Create Dictionary    Authorization=Bearer ${tunniste}
    ${ilman_runkoa}=    PATCH    ${API}/notifications/read    headers=${otsakkeet}    expected_status=any
    Should Be Equal As Integers    ${ilman_runkoa.status_code}    400
    ${liikaa}=    Evaluate    {"ids": [$ilmoitukset[1]] * 101}
    ${vastaus}=    Tee Kirjautunut Pyynto    PATCH    /notifications/read    ${liikaa}
    Should Be Equal As Integers    ${vastaus.status_code}    400
    FOR    ${runko}    IN    {}    {"ids": []}    {"ids": "x"}    {"ids": [123]}    {"ids": ["eiole"]}
    ...    {"ids": None}    {"ids": {"$ne": None}}    {"ids": [{"$ne": None}]}    {"all": "true"}
    ...    {"all": False}    {"all": 1}    {"all": {"$ne": False}}
        Luetuksi Merkinta Hylataan    ${runko}
    END
    ${lista}=    Hae Ilmoitukset
    Should Be Equal As Integers    ${lista}[unreadCount]    2
    Merkitse Luetuksi    {"all": True}    0
    ${lista}=    Hae Ilmoitukset
    ${lukemattomat}=    Evaluate    [n for n in $lista['notifications'] if n['readAt'] is None]
    Should Be Empty    ${lukemattomat}
    [Teardown]    Palauta Kayttajan C Ilmoitusasetukset

Kellon lista, luetuksi merkintä ja Mark all as read
    [Documentation]    TC15-038. Odotettu tulos: kun sivu ladataan ilmoitusten ollessa päällä,
    ...    sivu luo kaksi erääntyvää ilmoitusta itse. Kellon merkissä on 2 ja kuvakkeen
    ...    nimi on "Notifications, 2 unread". Paneelissa on kaksi lukematonta ilmoitusta.
    ...    Ilmoituksen klikkaus sulkee paneelin ja pienentää määrän yhteen. Mark all as
    ...    read poistaa merkin, kaikki ilmoitukset näkyvät luettuina ja painike lukittuu.
    ...    Lukemattomia ei ole rajapinnassa eikä sivun uudelleenlatauksen jälkeen.
    ...    Lopuksi ilmoitusasetukset palautetaan.
    [Tags]    selain    ilmoitukset
    Vaihda Kayttajaan    C
    Pysayta Selaimen Tarkistukset
    ${vastaus}=    Laheta Asetukset    ${VAIN_KALENTERI}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    Merkitse Luetuksi    {"all": True}    0
    ${eka}=    Luo Merkinta    ${ETULIITE} kello yksi    5    12:00    13:00
    ${toka}=    Luo Merkinta    ${ETULIITE} kello kaksi    5    14:00    15:00
    Mene Asetuksiin
    Wait Until Keyword Succeeds    15s    0.5s
    ...    Get Text    id=header-notifications-count    ==    2
    Get Attribute    id=header-notifications-button    aria-label    ==    Notifications, 2 unread
    Click    id=header-notifications-button
    Wait For Elements State    id=header-notifications-list    visible    timeout=5s
    Get Element Count    id=header-notifications-list >> .notification-item-unread    ==    2
    Get Element States    id=header-notifications-mark-all    contains    enabled
    Click    .notification-item-unread >> text="${eka}[title]"
    Wait For Elements State    id=header-notifications-panel    detached    timeout=5s
    Wait Until Keyword Succeeds    10s    0.5s
    ...    Get Text    id=header-notifications-count    ==    1
    Get Attribute    id=header-notifications-button    aria-label    ==    Notifications, 1 unread
    Click    id=header-notifications-button
    Wait For Elements State    id=header-notifications-list    visible    timeout=5s
    Get Element Count    id=header-notifications-list >> .notification-item-unread    ==    1
    Click    id=header-notifications-mark-all
    Wait For Elements State    id=header-notifications-count    detached    timeout=10s
    Get Element Count    id=header-notifications-list >> .notification-item-unread    ==    0
    Get Element States    id=header-notifications-mark-all    contains    disabled
    Get Attribute    id=header-notifications-button    aria-label    ==    Notifications
    Wait Until Keyword Succeeds    10s    0.5s    Lukemattomia On    0
    Mene Asetuksiin
    Wait For Elements State    id=header-notifications-button    visible    timeout=10s
    Get Element Count    id=header-notifications-count    ==    0
    [Teardown]    Palauta Kayttajan C Ilmoitusasetukset

Ilmoituksen klikkaus avaa oikean sivun
    [Documentation]    TC15-039. Odotettu tulos: kalenterimerkinnän ilmoituksen (eventStart)
    ...    klikkaus kellon listassa avaa Calendar-sivun, ja tehtävän eräpäivä-ilmoituksen
    ...    (taskDue) klikkaus avaa Tasks-sivun. Sivupalkin aktiivinen kohta vaihtuu, ja
    ...    klikattu ilmoitus merkitään luetuksi. Tehtävän osa ohitetaan ennen klo 9.00
    ...    Helsingin aikaa. Lopuksi ilmoitusasetukset palautetaan.
    [Tags]    selain    ilmoitukset
    Vaihda Kayttajaan    C
    Pysayta Selaimen Tarkistukset
    ${vastaus}=    Laheta Asetukset
    ...    {"notifications": {"enabled": True, "eventStart": {"enabled": True, "leadMinutes": 10080}, "taskDue": {"enabled": True, "timing": "sameDay"}}}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    Merkitse Luetuksi    {"all": True}    0
    ${merkinta}=    Luo Merkinta    ${ETULIITE} avaa kalenterin    5    16:00    17:00
    ${tunti}=    Helsingin Tunti
    ${tehtavat_mukana}=    Evaluate    ${tunti} >= 9
    IF    ${tehtavat_mukana}
        ${projekti}=    Luo Projekti Oletussarakkeilla    ${ETULIITE} avattava projekti
        ${tanaan}=    Helsingin Paiva    0
        Luo Tehtava Rajapinnalla    ${ETULIITE} avaa tehtävät    projectId=${projekti}    dueDate=${tanaan}
    END
    Avaa Ilmoitus Kellosta    ${merkinta}[title]    eventStart
    Wait For Elements State    h1 >> text="Calendar"    visible    timeout=10s
    Get Text    .sidebar-item.active    ==    Calendar
    IF    ${tehtavat_mukana}
        Avaa Ilmoitus Kellosta    ${ETULIITE} avaa tehtävät    taskDue
        Wait For Elements State    h1 >> text="Tasks"    visible    timeout=10s
        Get Text    .sidebar-item.active    ==    Tasks
    ELSE
        Log    Tehtävän ilmoitus ohitettiin, koska kello on alle 9.00 (klo ${tunti})    WARN
    END
    Wait Until Keyword Succeeds    10s    0.5s    Lukemattomia On    0
    [Teardown]    Palauta Kayttajan C Ilmoitusasetukset

Ilmoitukset eivät näy toiselle käyttäjälle
    [Documentation]    TC15-040. Odotettu tulos: käyttäjän A ilmoitus ei näy käyttäjän C
    ...    ilmoituslistassa (ei otsikkoa, ilmoituksen eikä merkinnän tunnistetta), eikä
    ...    C:n tarkistus luo ilmoitusta A:n merkinnästä. C:n luetuksi merkintä A:n
    ...    ilmoituksen tunnisteella ja C:n Mark all as read eivät merkitse A:n ilmoitusta
    ...    luetuksi, ja A:n lukemattomien määrä pysyy samana. Lopuksi A:n ilmoitus
    ...    merkitään luetuksi, A:n merkintä poistetaan ja kummankin käyttäjän
    ...    ilmoitusasetukset palautetaan oletuksiin.
    [Tags]    api    tietoturva    ilmoitukset
    Vaihda Kayttajaan    A
    Pysayta Selaimen Tarkistukset
    ${vastaus}=    Laheta Asetukset
    ...    {"notifications": {"enabled": True, "eventStart": {"enabled": True, "leadMinutes": 10080}, "taskDue": {"enabled": False}, "longTimer": {"enabled": False}}}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ${a_merkinta}=    Luo Merkinta    ${ETULIITE} A:n ilmoitus    2    18:00    19:00
    Set Test Variable    ${A_MERKINTA_ID}    ${a_merkinta}[_id]
    ${tulos}=    Tarkista Ilmoitukset
    ${luodut}=    Ilmoitukset Kohteelle    ${tulos}[created]    ${a_merkinta}[_id]
    Length Should Be    ${luodut}    1
    ${a_ilmoitus}=    Set Variable    ${luodut}[0][_id]
    Set Test Variable    ${A_ILMOITUS_ID}    ${a_ilmoitus}
    ${a_lukemattomat}=    Set Variable    ${tulos}[unreadCount]
    Vaihda Kayttajaan    C
    Pysayta Selaimen Tarkistukset
    ${vastaus}=    Laheta Asetukset    {"notifications": {"enabled": True, "eventStart": {"enabled": True, "leadMinutes": 10080}}}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ${tulos}=    Tarkista Ilmoitukset
    ${luodut}=    Ilmoitukset Kohteelle    ${tulos}[created]    ${a_merkinta}[_id]
    Should Be Empty    ${luodut}    msg=Käyttäjän C tarkistus loi ilmoituksen A:n merkinnästä
    ${lista}=    Tee Kirjautunut Pyynto    GET    /notifications
    Should Be Equal As Integers    ${lista.status_code}    200
    Should Not Contain    ${lista.text}    ${a_merkinta}[title]
    Should Not Contain    ${lista.text}    ${a_ilmoitus}
    Should Not Contain    ${lista.text}    ${a_merkinta}[_id]
    ${runko}=    Evaluate    {'ids': [$a_ilmoitus]}
    ${vastaus}=    Tee Kirjautunut Pyynto    PATCH    /notifications/read    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    Merkitse Luetuksi    {"all": True}    0
    Vaihda Kayttajaan    A
    ${lista}=    Hae Ilmoitukset
    Should Be Equal As Integers    ${lista}[unreadCount]    ${a_lukemattomat}
    ${a_omat}=    Evaluate    [n for n in $lista['notifications'] if n['_id'] == $a_ilmoitus]
    Length Should Be    ${a_omat}    1
    Should Be Equal    ${a_omat}[0][readAt]    ${None}    msg=Käyttäjä C merkitsi A:n ilmoituksen luetuksi
    [Teardown]    Siivoa Ilmoitusten Eristystesti

Merkinnän uusi alkamisaika luo uuden ilmoituksen
    [Documentation]    TC15-042. Odotettu tulos: merkinnästä syntyy ilmoitus alkamisajalla
    ...    12:00. Kun merkinnän alkamisaika muutetaan klo 14:00:ksi, tarkistus luo uuden
    ...    ilmoituksen uudella ajalla, ja vanha ilmoitus säilyy listassa vanhalla
    ...    tekstillä. Merkinnällä on lopuksi täsmälleen kaksi ilmoitusta, eikä uusi
    ...    tarkistus luo kolmatta. Lopuksi ilmoitusasetukset palautetaan.
    [Tags]    api    ilmoitukset
    Vaihda Kayttajaan    C
    Pysayta Selaimen Tarkistukset
    ${vastaus}=    Laheta Asetukset    {"notifications": {"enabled": True, "eventStart": {"enabled": True, "leadMinutes": 10080}}}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ${merkinta}=    Luo Merkinta    ${ETULIITE} siirtyvä merkintä    3    12:00    13:00
    ${tulos}=    Tarkista Ilmoitukset
    ${luodut}=    Ilmoitukset Kohteelle    ${tulos}[created]    ${merkinta}[_id]
    Length Should Be    ${luodut}    1
    Should Contain    ${luodut}[0][body]    at 12:00
    ${runko}=    Create Dictionary    title=${merkinta}[title]    date=${merkinta}[date]
    ...    allDay=${False}    startTime=14:00    endTime=15:00
    ${vastaus}=    Tee Kirjautunut Pyynto    PATCH    /calendar-events/${merkinta}[_id]    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ...    msg=Merkinnän muutos palautti ${vastaus.status_code}: ${vastaus.text}
    ${tulos}=    Tarkista Ilmoitukset
    ${luodut}=    Ilmoitukset Kohteelle    ${tulos}[created]    ${merkinta}[_id]
    Length Should Be    ${luodut}    1    msg=Uusi alkamisaika ei luonut uutta ilmoitusta
    Should Contain    ${luodut}[0][body]    at 14:00
    ${tulos}=    Tarkista Ilmoitukset
    ${luodut}=    Ilmoitukset Kohteelle    ${tulos}[created]    ${merkinta}[_id]
    Should Be Empty    ${luodut}
    ${lista}=    Hae Ilmoitukset
    ${kaikki}=    Ilmoitukset Kohteelle    ${lista}[notifications]    ${merkinta}[_id]
    Length Should Be    ${kaikki}    2
    ${tekstit}=    Evaluate    sorted(' at 12:00 ' in n['body'] for n in $kaikki)
    Should Be Equal    ${tekstit}    ${{ [False, True] }}    msg=Vanhan ilmoituksen teksti muuttui: ${kaikki}
    [Teardown]    Palauta Kayttajan C Ilmoitusasetukset

Juuri käynnistetty ajastin ei tee ilmoitusta
    [Documentation]    TC15-043. Odotettu tulos: kun pitkän ajastimen ilmoitus on päällä
    ...    tunnin rajalla ja ajastin on juuri käynnistetty, tarkistus ei luo
    ...    longTimer-ilmoitusta. Varsinainen tunnin jälkeen tuleva ilmoitus testataan
    ...    käsin (TC15-046). Lopuksi ajastin poistetaan ja ilmoitusasetukset palautetaan.
    [Tags]    api    ilmoitukset
    Vaihda Kayttajaan    C
    Pysayta Selaimen Tarkistukset
    ${vastaus}=    Laheta Asetukset    {"notifications": {"enabled": True, "longTimer": {"enabled": True, "afterHours": 1}}}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ${projekti}=    Luo Projekti Oletussarakkeilla    ${ETULIITE} ajastinprojekti
    Run Keyword And Ignore Error    Tee Kirjautunut Pyynto    DELETE    /active-timer
    ${nyt}=    Evaluate    int(time.time() * 1000) - 240000    modules=time
    ${runko}=    Create Dictionary    projectId=${projekti}    now=${nyt}
    ${vastaus}=    Tee Kirjautunut Pyynto    POST    /active-timer/start    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    201
    ${tulos}=    Tarkista Ilmoitukset
    ${ajastimet}=    Evaluate    [n for n in $tulos['created'] if n['type'] == 'longTimer']
    Should Be Empty    ${ajastimet}    msg=Juuri käynnistetystä ajastimesta syntyi ilmoitus
    ${lista}=    Hae Ilmoitukset
    ${ajastimet}=    Evaluate    [n for n in $lista['notifications'] if n['type'] == 'longTimer']
    Should Be Empty    ${ajastimet}
    [Teardown]    Siivoa Ajastintesti


*** Keywords ***
Valmistele Asetustestit
    [Documentation]    Kirjaa käyttäjän A sisään, palauttaa hänen asetuksensa ja
    ...    näkymävalintansa oletuksiin ja luo hänelle projektin ja tehtävän
    ...    eristystestiä varten. Rekisteröi käyttäjän C toiseen selainistuntoon ja luo
    ...    hänelle dataa jokaisesta päätyypistä: projekti oletussarakkeilla, tehtävä,
    ...    muistiinpano, aikakirjaus, kansio ja alikansio, tiedosto alikansiossa ja
    ...    projektiton tiedosto, kalenterimerkintä, AI-keskustelu (ei OpenAI-kutsua),
    ...    käynnissä oleva ajastin ja ilmoitus. Käyttäjän C selainistunnolle annetaan
    ...    työpöytäilmoitusten lupa.
    ${tunniste}=    Generate Random String    6    [LOWER][NUMBERS]
    Set Suite Variable    ${ETULIITE}    Robot ${tunniste}
    Set Suite Variable    ${TIEDOSTOKANSIO}    ${TEMPDIR}${/}kreniter-robot-asetukset-${tunniste}
    Create Directory    ${TIEDOSTOKANSIO}
    ${keskustelut}=    Create List
    Set Suite Variable    ${LUODUT_KESKUSTELUT}    ${keskustelut}
    ${ruudut}=    Create List    settings-ai-calendar    settings-ai-timer    settings-ai-image-generation
    ...    settings-ai-file-reading
    Set Suite Variable    ${AI_RUUDUT}    ${ruudut}
    Avaa Selain
    ${konteksti_a}=    New Context    viewport={'width': 1280, 'height': 900}
    New Page    ${URL}
    Kirjaudu Sisaan
    Set Suite Variable    ${KONTEKSTI_A}    ${konteksti_a}
    Palauta Oletusasetukset
    Palauta Nakymavalinnat
    ${a}=    Tee Kirjautunut Pyynto    GET    /users/me
    Set Suite Variable    ${A_KAYTTAJA_ID}    ${a.json()}[user][_id]
    Set Suite Variable    ${A_PROJEKTIN_NIMI}    ${ETULIITE} A-eristysprojekti
    ${a_projekti}=    Luo Projekti Oletussarakkeilla    ${A_PROJEKTIN_NIMI}
    Set Suite Variable    ${A_PROJEKTI_ID}    ${a_projekti}
    ${a_tehtava}=    Luo Tehtava Rajapinnalla    ${ETULIITE} A-eristystehtävä    projectId=${a_projekti}
    Set Suite Variable    ${A_TEHTAVA_ID}    ${a_tehtava}
    ${konteksti_c}=    New Context    viewport={'width': 1280, 'height': 900}
    ...    permissions=${{ ['notifications'] }}
    New Page    ${URL}
    ${sahkoposti}=    Luo Testisahkoposti
    Rekisteroidy    ${sahkoposti}
    Set Suite Variable    ${KONTEKSTI_C}    ${konteksti_c}
    Luo Kayttajan C Testidata

Luo Kayttajan C Testidata
    [Documentation]    Luo aktiiviselle käyttäjälle C datan lataus- ja poistotesteissä
    ...    tarkistettavat tiedot rajapinnan kautta ja tallentaa nimet ja sisällöt.
    Set Suite Variable    ${C_PROJEKTIN_NIMI}    ${ETULIITE} C-projekti
    Set Suite Variable    ${C_KANSIO}    ${ETULIITE} C-kansio
    Set Suite Variable    ${C_ALIKANSIO}    Alikansio äö
    Set Suite Variable    ${C_TIEDOSTO}    Raportti äöå.txt
    Set Suite Variable    ${C_SISALTO}    Käyttäjän C tiedosto, ääkköset äöå ÄÖÅ
    Set Suite Variable    ${C_PROJEKTITON_TIEDOSTO}    projektiton.txt
    Set Suite Variable    ${C_PROJEKTITON_SISALTO}    Projektiton tiedosto
    ${projekti_id}=    Luo Projekti Oletussarakkeilla    ${C_PROJEKTIN_NIMI}
    Set Suite Variable    ${C_PROJEKTI_ID}    ${projekti_id}
    Luo Tehtava Rajapinnalla    ${ETULIITE} C-tehtävä    projectId=${projekti_id}
    ${runko}=    Create Dictionary    title=${ETULIITE} C-muistiinpano    projectId=${projekti_id}
    ${vastaus}=    Tee Kirjautunut Pyynto    POST    /notes    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    201
    Kirjaa Aikaa Rajapinnalla    ${projekti_id}
    ${runko}=    Create Dictionary    name=${C_KANSIO}    projectId=${projekti_id}
    ${kansio}=    Tee Kirjautunut Pyynto    POST    /folders    ${runko}
    Should Be Equal As Integers    ${kansio.status_code}    201
    ${runko}=    Create Dictionary    name=${C_ALIKANSIO}    projectId=${projekti_id}
    ...    parentFolderId=${kansio.json()}[_id]
    ${alikansio}=    Tee Kirjautunut Pyynto    POST    /folders    ${runko}
    Should Be Equal As Integers    ${alikansio.status_code}    201
    ${vastaus}=    Lataa Tiedosto Rajapinnalla    ${C_TIEDOSTO}    ${C_SISALTO}
    ...    projekti_id=${projekti_id}    kansio_id=${alikansio.json()}[_id]
    Should Be Equal As Integers    ${vastaus.status_code}    201
    ${vastaus}=    Lataa Tiedosto Rajapinnalla    ${C_PROJEKTITON_TIEDOSTO}    ${C_PROJEKTITON_SISALTO}
    Should Be Equal As Integers    ${vastaus.status_code}    201
    ${runko}=    Create Dictionary    title=${ETULIITE} C-merkintä    date=2026-08-10    allDay=${True}
    ${vastaus}=    Tee Kirjautunut Pyynto    POST    /calendar-events    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    201
    ${runko}=    Create Dictionary
    ${vastaus}=    Tee Kirjautunut Pyynto    POST    /ai/conversations    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    201
    ${nyt}=    Evaluate    int(time.time() * 1000)    modules=time
    ${runko}=    Create Dictionary    projectId=${projekti_id}    now=${nyt}
    ${vastaus}=    Tee Kirjautunut Pyynto    POST    /active-timer/start    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    201
    ${vastaus}=    Laheta Asetukset    {"notifications": {"enabled": True, "eventStart": {"enabled": True, "leadMinutes": 10080}}}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    Set Suite Variable    ${C_MUISTUTUS}    ${ETULIITE} C-muistutus
    ${muistutus}=    Luo Merkinta    ${C_MUISTUTUS}    2    12:00    13:00
    Tarkista Ilmoitukset
    ${lista}=    Hae Ilmoitukset
    Length Should Be    ${lista}[notifications]    1    msg=Käyttäjälle C syntyi ${lista}
    Should Be Equal    ${lista}[notifications][0][refId]    ${muistutus}[_id]

Palauta Kayttajan C Ilmoitusasetukset
    [Documentation]    Testin loppusiivous: palauttaa käyttäjän C ilmoitusasetukset
    ...    oletuksiin (ilmoitukset pois päältä).
    Switch Context    ${KONTEKSTI_C}
    Palauta Ilmoitusasetukset

Pysayta Selaimen Tarkistukset
    [Documentation]    Kytkee aktiivisen käyttäjän ilmoitukset pois päältä ja lataa sivun
    ...    uudelleen. Sivu tarkistaa ilmoitukset itse vain, jos ne olivat päällä sivun
    ...    latautuessa, joten testi voi sen jälkeen kytkeä ne päälle rajapinnalla ilman,
    ...    että sivun oma tarkistus luo ilmoituksen testin ohi.
    ${vastaus}=    Laheta Asetukset    {"notifications": {"enabled": False}}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    Reload
    Wait For Elements State    h1    visible    timeout=20s
    Get Element Count    id=header-notifications-button    ==    0

Helsingin Tunti
    [Documentation]    Palauttaa kellonajan tunnin Helsingin aikaa (0-23).
    ${tunti}=    Evaluate    datetime.datetime.now(zoneinfo.ZoneInfo('Europe/Helsinki')).hour
    ...    modules=datetime,zoneinfo
    RETURN    ${tunti}

Helsingin Paiva
    [Documentation]    Palauttaa päivämäärän (VVVV-KK-PP) annetun päivämäärän päästä
    ...    tämänhetkisestä Helsingin päivästä (0 = tänään, -1 = eilen).
    [Arguments]    ${paivia}
    ${paiva}=    Evaluate
    ...    (datetime.datetime.now(zoneinfo.ZoneInfo('Europe/Helsinki')).date() + datetime.timedelta(days=int($paivia))).isoformat()
    ...    modules=datetime,zoneinfo
    RETURN    ${paiva}

Luo Merkinta
    [Documentation]    Luo aktiiviselle käyttäjälle kalenterimerkinnän annetun päivämäärän
    ...    päähän (Helsingin aikaa) alkamis- ja päättymisajalla ja palauttaa merkinnän.
    [Arguments]    ${otsikko}    ${paivia}    ${alku}    ${loppu}
    ${paiva}=    Helsingin Paiva    ${paivia}
    ${runko}=    Create Dictionary    title=${otsikko}    date=${paiva}    allDay=${False}
    ...    startTime=${alku}    endTime=${loppu}
    ${vastaus}=    Tee Kirjautunut Pyynto    POST    /calendar-events    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    201
    ...    msg=Merkinnän luonti palautti ${vastaus.status_code}: ${vastaus.text}
    RETURN    ${vastaus.json()}

Luo Pian Alkava Merkinta
    [Documentation]    Luo merkinnän, joka alkaa annetun minuuttimäärän päästä (Helsingin
    ...    aikaa, minuutin tarkkuudella alaspäin) ja päättyy 30 minuuttia myöhemmin tai
    ...    viimeistään klo 23.59. Palauttaa merkinnän, tai None, jos merkintä alkaisi
    ...    vasta klo 23.59, jolloin päättymisaika ei mahdu samalle päivälle.
    [Arguments]    ${otsikko}    ${minuutteja}
    ${ajat}=    Evaluate
    ...    (lambda a: (a.date().isoformat(), a.strftime('%H:%M'), min(a + datetime.timedelta(minutes=30), a.replace(hour=23, minute=59)).strftime('%H:%M')))(datetime.datetime.now(zoneinfo.ZoneInfo('Europe/Helsinki')) + datetime.timedelta(minutes=int($minuutteja)))
    ...    modules=datetime,zoneinfo
    IF    $ajat[1] == $ajat[2]
        Log    Pian alkavaa merkintää ei luotu, koska se alkaisi klo 23.59    WARN
        RETURN    ${None}
    END
    ${runko}=    Create Dictionary    title=${otsikko}    date=${ajat}[0]    allDay=${False}
    ...    startTime=${ajat}[1]    endTime=${ajat}[2]
    ${vastaus}=    Tee Kirjautunut Pyynto    POST    /calendar-events    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    201
    ...    msg=Merkinnän luonti palautti ${vastaus.status_code}: ${vastaus.text}
    RETURN    ${vastaus.json()}

Tarkista Ilmoitukset
    [Documentation]    Pyytää aktiivisen käyttäjän erääntyvät ilmoitukset (POST
    ...    /notifications/check) ja palauttaa vastauksen: created (tämän kutsun luomat)
    ...    ja unreadCount.
    ${vastaus}=    Tee Kirjautunut Pyynto    POST    /notifications/check
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ...    msg=Ilmoitusten tarkistus palautti ${vastaus.status_code}: ${vastaus.text}
    Log    Luodut ilmoitukset: ${vastaus.json()}[created]
    RETURN    ${vastaus.json()}

Hae Ilmoitukset
    [Documentation]    Palauttaa aktiivisen käyttäjän ilmoituslistan (GET /notifications):
    ...    notifications ja unreadCount.
    ${vastaus}=    Tee Kirjautunut Pyynto    GET    /notifications
    Should Be Equal As Integers    ${vastaus.status_code}    200
    RETURN    ${vastaus.json()}

Ilmoitukset Kohteelle
    [Documentation]    Palauttaa listasta ilmoitukset, jotka koskevat annettua merkintää,
    ...    tehtävää tai ajastinta (refId).
    [Arguments]    ${ilmoitukset}    ${kohde_id}
    ${tulos}=    Evaluate    [n for n in $ilmoitukset if n.get('refId') == $kohde_id]
    RETURN    ${tulos}

Lukemattomia On
    [Documentation]    Tarkistaa rajapinnasta aktiivisen käyttäjän lukemattomien
    ...    ilmoitusten määrän.
    [Arguments]    ${maara}
    ${lista}=    Hae Ilmoitukset
    Should Be Equal As Integers    ${lista}[unreadCount]    ${maara}

Merkitse Luetuksi
    [Documentation]    Lähettää PATCH /notifications/read -pyynnön, jonka runko annetaan
    ...    Python-lausekkeena, ja tarkistaa vastauksen lukemattomien määrän.
    [Arguments]    ${runko_teksti}    ${odotetut_lukemattomat}
    ${runko}=    Evaluate    ${runko_teksti}
    ${vastaus}=    Tee Kirjautunut Pyynto    PATCH    /notifications/read    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ...    msg=${runko_teksti} palautti ${vastaus.status_code}: ${vastaus.text}
    Should Be Equal As Integers    ${vastaus.json()}[unreadCount]    ${odotetut_lukemattomat}

Luetuksi Merkinta Hylataan
    [Documentation]    Tarkistaa, että PATCH /notifications/read hylkää rungon vastauksella
    ...    400 ja viestillä Invalid notification IDs. Jatkaa virheen jälkeen.
    [Arguments]    ${runko_teksti}
    ${runko}=    Evaluate    ${runko_teksti}
    ${vastaus}=    Tee Kirjautunut Pyynto    PATCH    /notifications/read    ${runko}
    Run Keyword And Continue On Failure    Should Be Equal As Integers    ${vastaus.status_code}    400
    ...    msg=${runko_teksti} palautti ${vastaus.status_code}: ${vastaus.text}
    IF    ${vastaus.status_code} == 400
        Run Keyword And Continue On Failure    Should Be Equal    ${vastaus.json()}[error]    ${LUKUVIRHE}
    END

Avaa Ilmoitus Kellosta
    [Documentation]    Lataa sivun uudelleen, jolloin sivu luo erääntyvät ilmoitukset, odottaa
    ...    lukemattomien merkkiä, avaa kellon listan ja klikkaa annetun tyyppistä ja
    ...    otsikkoista ilmoitusta.
    [Arguments]    ${otsikko}    ${tyyppi}
    Mene Asetuksiin
    Wait For Elements State    id=header-notifications-count    visible    timeout=15s
    Click    id=header-notifications-button
    Wait For Elements State    id=header-notifications-list    visible    timeout=5s
    Click    .notification-item[data-notification-type="${tyyppi}"] >> text="${otsikko}"
    Wait For Elements State    id=header-notifications-panel    detached    timeout=5s

Siivoa Ilmoitusten Eristystesti
    [Documentation]    TC15-040:n loppusiivous: merkitsee käyttäjän A testi-ilmoituksen
    ...    luetuksi, poistaa A:n merkinnän ja palauttaa A:n asetukset ja C:n
    ...    ilmoitusasetukset oletuksiin.
    Switch Context    ${KONTEKSTI_A}
    ${ilmoitus}=    Get Variable Value    ${A_ILMOITUS_ID}    ${None}
    IF    $ilmoitus is not None
        ${runko}=    Evaluate    {'ids': [$ilmoitus]}
        Run Keyword And Ignore Error    Tee Kirjautunut Pyynto    PATCH    /notifications/read    ${runko}
    END
    ${merkinta}=    Get Variable Value    ${A_MERKINTA_ID}    ${None}
    IF    $merkinta is not None
        Run Keyword And Ignore Error    Tee Kirjautunut Pyynto    DELETE    /calendar-events/${merkinta}
    END
    Palauta Kayttajan A Oletukset
    Palauta Kayttajan C Ilmoitusasetukset

Siivoa Tiedostojen Lukutesti
    [Documentation]    TC15-050:n loppusiivous: poistaa käyttäjän A Files-testitiedoston ja
    ...    palauttaa A:n asetukset oletuksiin. Keskustelu liitteineen poistetaan
    ...    testijoukon lopussa.
    Switch Context    ${KONTEKSTI_A}
    ${tiedosto}=    Get Variable Value    ${LUETTAVA_TIEDOSTO}    ${None}
    IF    $tiedosto is not None
        Run Keyword And Ignore Error    Tee Kirjautunut Pyynto    DELETE    /files/${tiedosto}
    END
    Palauta Kayttajan A Oletukset

Siivoa Ajastintesti
    [Documentation]    TC15-043:n loppusiivous: poistaa käyttäjän C ajastimen ilman
    ...    kirjausta ja palauttaa ilmoitusasetukset oletuksiin.
    Switch Context    ${KONTEKSTI_C}
    Run Keyword And Ignore Error    Tee Kirjautunut Pyynto    DELETE    /active-timer
    Palauta Ilmoitusasetukset

Vaihda Kayttajaan
    [Documentation]    Vaihtaa aktiivisen selainistunnon käyttäjän A tai C istuntoon.
    [Arguments]    ${kayttaja}
    IF    '${kayttaja}' == 'A'
        Switch Context    ${KONTEKSTI_A}
    ELSE
        Switch Context    ${KONTEKSTI_C}
    END

Mene Asetuksiin
    [Documentation]    Lataa sivun uudelleen ja avaa Settings-sivun sivupalkista.
    Reload
    Click    .sidebar-item >> text="Settings"
    Wait For Elements State    h1 >> text="Settings"    visible    timeout=10s
    Wait For Load State    networkidle    timeout=10s

Mene Filesiin
    [Documentation]    Avaa Files-sivun sivupalkista ja odottaa projektivalikon.
    Click    .sidebar-item >> text="Files"
    Wait For Elements State    h1 >> text="Files"    visible    timeout=10s
    Wait For Elements State    id=files-project    visible    timeout=10s
    Wait For Load State    networkidle    timeout=10s

Avaa Toinen Istunto
    [Documentation]    Avaa uuden, puhtaan selainistunnon etusivulle ilman kirjautumista,
    ...    kuten uusi selain. Istunto suljetaan avainsanalla Sulje Toinen Istunto.
    ${konteksti}=    New Context    viewport={'width': 1280, 'height': 900}
    New Page    ${URL}
    Set Test Variable    ${TOINEN_ISTUNTO}    ${konteksti}

Sulje Toinen Istunto
    [Documentation]    Sulkee testin avaaman toisen selainistunnon, jos sellainen on auki,
    ...    ja palaa käyttäjän A istuntoon.
    ${konteksti}=    Get Variable Value    ${TOINEN_ISTUNTO}    ${None}
    IF    $konteksti is not None
        Run Keyword And Ignore Error    Close Context    ${konteksti}
        Set Test Variable    ${TOINEN_ISTUNTO}    ${None}
    END
    Switch Context    ${KONTEKSTI_A}

Sulje Toinen Istunto Ja Palauta Oletukset
    [Documentation]    Testin loppusiivous: sulkee toisen istunnon ja palauttaa käyttäjän A
    ...    asetukset ja näkymävalinnat oletuksiin.
    Run Keyword And Ignore Error    Sulje Toinen Istunto
    Palauta Kayttajan A Oletukset

Palauta Kayttajan A Oletukset
    [Documentation]    Testin loppusiivous: palauttaa käyttäjän A asetukset (tumma teema,
    ...    AI-ominaisuudet päällä, ääni cedar) ja näkymävalinnat oletuksiin.
    Switch Context    ${KONTEKSTI_A}
    Palauta Oletusasetukset
    Palauta Nakymavalinnat

Teema On
    [Documentation]    Odottaa, että sivulla on annettu teema (dark tai light): html-elementin
    ...    data-theme ja teeman värimuuttuja --color-scheme vastaavat sitä.
    [Arguments]    ${teema}
    Wait Until Keyword Succeeds    10s    0.5s    Tarkista Teema    ${teema}

Tarkista Teema
    [Documentation]    Tarkistaa kerran, että sivun teema on annettu teema.
    [Arguments]    ${teema}
    ${tila}=    Evaluate JavaScript    ${None}
    ...    () => [document.documentElement.getAttribute('data-theme'), getComputedStyle(document.documentElement).getPropertyValue('--color-scheme').trim()]
    Should Be Equal    ${tila}[0]    ${teema}    msg=data-theme on ${tila}[0], odotettiin ${teema}
    Should Be Equal    ${tila}[1]    ${teema}    msg=--color-scheme on ${tila}[1], odotettiin ${teema}

Laheta Asetukset
    [Documentation]    Lähettää PUT /settings -pyynnön, jonka runko annetaan Python-lausekkeena,
    ...    ja palauttaa vastauksen.
    [Arguments]    ${runko_teksti}
    ${runko}=    Evaluate    ${runko_teksti}
    ${vastaus}=    Tee Kirjautunut Pyynto    PUT    /settings    ${runko}
    RETURN    ${vastaus}

Asetus Hylataan
    [Documentation]    Tarkistaa, että PUT /settings hylkää rungon vastauksella 400. Jos
    ...    virheviesti annetaan, myös sen pitää täsmätä. Jatkaa virheen jälkeen, jotta
    ...    kaikki tapaukset raportoidaan kerralla.
    [Arguments]    ${runko_teksti}    ${viesti}=${None}
    ${vastaus}=    Laheta Asetukset    ${runko_teksti}
    Run Keyword And Continue On Failure    Should Be Equal As Integers    ${vastaus.status_code}    400
    ...    msg=${runko_teksti} palautti ${vastaus.status_code}: ${vastaus.text}
    IF    $viesti is not None and ${vastaus.status_code} == 400
        Run Keyword And Continue On Failure    Should Be Equal    ${vastaus.json()}[error]    ${viesti}
        ...    msg=${runko_teksti}: väärä virheviesti
    END

Asetus On
    [Documentation]    Hakee asetukset rajapinnasta ja tarkistaa lausekkeen arvon. Lausekkeessa
    ...    asetukset ovat muuttujassa s, esim. s['appearance']['theme'].
    [Arguments]    ${lauseke}    ${odotettu}
    ${vastaus}=    Tee Kirjautunut Pyynto    GET    /settings
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ${nimiavaruus}=    Create Dictionary    s=${vastaus.json()}
    ${arvo}=    Evaluate    ${lauseke}    namespace=${nimiavaruus}
    Should Be Equal    ${arvo}    ${odotettu}

Odota Asetusta
    [Documentation]    Odottaa enintään 10 sekuntia, että taustalla tallentuva asetus näkyy
    ...    rajapinnassa odotetulla arvolla.
    [Arguments]    ${lauseke}    ${odotettu}
    Wait Until Keyword Succeeds    10s    0.5s    Asetus On    ${lauseke}    ${odotettu}

Kaikki AI-ominaisuudet Ovat
    [Documentation]    Tarkistaa, että asetusten kaikki neljä AI-ominaisuutta ovat annetussa
    ...    tilassa.
    [Arguments]    ${asetukset}    ${tila}
    FOR    ${ominaisuus}    IN    calendar    timer    imageGeneration    fileReading
        Should Be Equal    ${asetukset}[ai][assistant][capabilities][${ominaisuus}]    ${tila}
    END

Kalenterin Tallennettu Nakyma On
    [Documentation]    Tarkistaa, että rajapintaan tallennettu kalenterin näkymä on annettu.
    [Arguments]    ${nakyma}
    ${vastaus}=    Tee Kirjautunut Pyynto    GET    /calendar-view
    Should Be Equal As Integers    ${vastaus.status_code}    200
    Should Be Equal    ${vastaus.json()}[view]    ${nakyma}

Filesin Tallennettu Projekti On
    [Documentation]    Tarkistaa, että rajapintaan tallennettu Filesin projektivalinta on
    ...    annettu (None = ei valintaa).
    [Arguments]    ${projekti_id}
    ${vastaus}=    Tee Kirjautunut Pyynto    GET    /files-view
    Should Be Equal As Integers    ${vastaus.status_code}    200
    Should Be Equal    ${vastaus.json()}[selectedProjectId]    ${projekti_id}

Tallenna Filesin Projekti
    [Documentation]    Lähettää Filesin projektivalinnan rajapintaan ja tarkistaa tilakoodin.
    [Arguments]    ${projekti_id}    ${odotettu_tila}
    ${runko}=    Create Dictionary    selectedProjectId=${projekti_id}
    ${vastaus}=    Tee Kirjautunut Pyynto    PUT    /files-view    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    ${odotettu_tila}
    ...    msg=Valinta ${projekti_id} palautti ${vastaus.status_code}: ${vastaus.text}

Hae Yhteenveto
    [Documentation]    Palauttaa aktiivisen käyttäjän tietojen määrät (GET /data/summary).
    ...    Reitti ei kuluta datan lataus- ja poistorajaa.
    ${vastaus}=    Tee Kirjautunut Pyynto    GET    /data/summary
    Should Be Equal As Integers    ${vastaus.status_code}    200
    RETURN    ${vastaus.json()}

Avaa Poistodialogi
    [Documentation]    Avaa Delete all app data -vahvistusdialogin.
    Click    id=settings-data-delete
    Wait For Elements State    id=settings-data-delete-dialog    visible    timeout=10s

Lue Zipista
    [Documentation]    Palauttaa zip-tiedoston sisällä olevan tiedoston tekstinä (UTF-8).
    [Arguments]    ${zip}    ${nimi}
    ${sisalto}=    Evaluate    zipfile.ZipFile($zip).read($nimi).decode('utf-8')    modules=zipfile
    RETURN    ${sisalto}

Lue Tiukin Raja
    [Documentation]    Lukee vastauksen pyyntörajaotsakkeista (draft-8) tiukimman rajan ja
    ...    palauttaa sen koon ja jäljellä olevat pyynnöt listana [q, r]. Otsakkeissa on
    ...    jokaisen reitin rajoittimen politiikka pilkulla erotettuna, esim.
    ...    RateLimit-Policy: "100000-in-15min"; q=100000; w=900, "5-in-1hr"; q=5; w=3600
    ...    ja RateLimit: "100000-in-15min"; r=99955; t=894, "5-in-1hr"; r=4; t=3600.
    [Arguments]    ${vastaus}
    ${politiikat}=    Evaluate
    ...    [(n, int(q)) for n, q in re.findall(r'"([^"]+)";\\s*q=(\\d+)', $vastaus.headers['RateLimit-Policy'])]
    ...    modules=re
    Should Not Be Empty    ${politiikat}    msg=Vastauksessa ei ole RateLimit-Policy-otsaketta
    ${tiukin}=    Evaluate    min($politiikat, key=lambda p: p[1])
    ${jaljella}=    Evaluate
    ...    int(re.search(r'"' + re.escape($tiukin[0]) + r'";\\s*r=(\\d+)', $vastaus.headers['RateLimit']).group(1))
    ...    modules=re
    ${tulos}=    Create List    ${tiukin}[1]    ${jaljella}
    RETURN    ${tulos}

Vastaus On WAV-aani
    [Documentation]    Tarkistaa, että vastaus on onnistunut WAV-ääni: 200, Content-Type
    ...    audio/wav, RIFF/WAVE-otsikko ja dataa 44 tavun otsikon jälkeen.
    [Arguments]    ${vastaus}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ...    msg=Äänireitti palautti ${vastaus.status_code}: ${vastaus.text[:200]}
    Should Be Equal    ${vastaus.headers}[Content-Type]    audio/wav
    ${otsikko}=    Evaluate    [$vastaus.content[:4], $vastaus.content[8:12]]
    Should Be Equal    ${otsikko}[0]    ${{ b'RIFF' }}
    Should Be Equal    ${otsikko}[1]    ${{ b'WAVE' }}
    ${pituus}=    Get Length    ${vastaus.content}
    Should Be True    ${pituus} > 44    msg=Äänessä ei ole dataa

Luo Keskustelu
    [Documentation]    Luo käyttäjälle A AI-keskustelun (ei OpenAI-kutsua) ja tallentaa sen
    ...    tunnisteen siivousta varten.
    ${runko}=    Create Dictionary
    ${vastaus}=    Tee Kirjautunut Pyynto    POST    /ai/conversations    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    201
    Append To List    ${LUODUT_KESKUSTELUT}    ${vastaus.json()}[_id]
    RETURN    ${vastaus.json()}[_id]

Laheta AI-viesti
    [Documentation]    Lähettää viestin keskusteluun, kirjaa AI:n vastauksen lokiin ja
    ...    palauttaa vastauksen sisällön. Viestiin voi liittää tiedoston (Tee Liite).
    [Arguments]    ${keskustelu_id}    ${viesti}    ${liite}=${None}
    ${runko}=    Create Dictionary    content=${viesti}
    IF    $liite is not None    Set To Dictionary    ${runko}    file=${liite}
    ${vastaus}=    Tee Kirjautunut Pyynto    POST
    ...    /ai/conversations/${keskustelu_id}/messages    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ...    msg=Viestin lähetys palautti ${vastaus.status_code}: ${vastaus.text}
    ${sisalto}=    Set Variable    ${vastaus.json()}
    Log    AI vastasi: ${sisalto}[assistantMessage][content]
    Log    Ehdotetut toiminnot: ${sisalto}[pendingActions]
    RETURN    ${sisalto}

Pyyda AI:lta Toiminto
    [Documentation]    Lähettää AI:lle pyynnön ja palauttaa ensimmäisen ehdotetun
    ...    toiminnon tunnisteen. Jos AI kysyy jotain eikä ehdota toimintoa, testi
    ...    vastaa kerran annetulla vahvistusviestillä kuten käyttäjä.
    [Arguments]    ${keskustelu_id}    ${pyynto}    ${vahvistus}
    ${vastaus}=    Laheta AI-viesti    ${keskustelu_id}    ${pyynto}
    ${toiminnot}=    Set Variable    ${vastaus}[pendingActions]
    IF    not $toiminnot
        ${vastaus}=    Laheta AI-viesti    ${keskustelu_id}    ${vahvistus}
        ${toiminnot}=    Set Variable    ${vastaus}[pendingActions]
    END
    Should Not Be Empty    ${toiminnot}    msg=AI ei ehdottanut toimintoa, katso AI:n vastaus lokista
    RETURN    ${toiminnot}[0][_id]

Merkinta Ei Ole Olemassa
    [Documentation]    Tarkistaa, ettei elokuussa 2026 ole annetun nimistä kalenterimerkintää.
    [Arguments]    ${otsikko}
    ${merkinnat}=    Tee Kirjautunut Pyynto    GET    /calendar-events?from=2026-08-01&to=2026-08-31
    Should Be Equal As Integers    ${merkinnat.status_code}    200
    Should Not Contain    ${merkinnat.text}    ${otsikko}
    ...    msg=Kalenterimerkintä luotiin, vaikka sen ei pitänyt

Siivoa Asetustestit
    [Documentation]    Palauttaa käyttäjän A asetukset ja näkymävalinnat oletuksiin ja
    ...    poistaa tämän ajon kalenterimerkinnät, AI-keskustelut ja projektit
    ...    tehtävineen. Poistaa käyttäjän C tilin sovelluksen kautta (tilin poisto
    ...    poistaa myös C:n tiedot) ja väliaikaiskansion. Epäonnistumisesta tulee
    ...    raporttiin varoitus.
    Run Keyword And Ignore Error    Switch Context    ${KONTEKSTI_A}
    ${tila}    ${viesti}=    Run Keyword And Ignore Error    Palauta Kayttajan A Oletukset
    IF    '${tila}' == 'FAIL'
        Log    Käyttäjän A asetuksia ei voitu palauttaa, tarkista Settings-sivu: ${viesti}    WARN
    END
    ${merkinnat}=    Tee Kirjautunut Pyynto    GET    /calendar-events?from=2026-08-01&to=2026-08-31
    IF    ${merkinnat.status_code} == 200
        FOR    ${merkinta}    IN    @{merkinnat.json()}
            IF    $merkinta['title'].startswith($ETULIITE)
                Run Keyword And Ignore Error
                ...    Tee Kirjautunut Pyynto    DELETE    /calendar-events/${merkinta}[_id]
            END
        END
    END
    FOR    ${keskustelu}    IN    @{LUODUT_KESKUSTELUT}
        Run Keyword And Ignore Error    Tee Kirjautunut Pyynto    DELETE    /ai/conversations/${keskustelu}
    END
    ${projektit}=    Tee Kirjautunut Pyynto    GET    /projects
    IF    ${projektit.status_code} == 200
        FOR    ${projekti}    IN    @{projektit.json()}
            IF    $projekti['name'].startswith($ETULIITE)
                Poista Projekti Tehtavineen    ${projekti}[_id]
            END
        END
    END
    ${konteksti_c}=    Get Variable Value    ${KONTEKSTI_C}    ${None}
    IF    $konteksti_c is not None
        Switch Context    ${KONTEKSTI_C}
        ${tila}    ${viesti}=    Run Keyword And Ignore Error    Poista Kayttaja C
        IF    '${tila}' == 'FAIL'
            Log    Käyttäjän C poisto epäonnistui, poista se Clerkin hallintapaneelista: ${viesti}    WARN
        END
    END
    Run Keyword And Ignore Error    Remove Directory    ${TIEDOSTOKANSIO}    recursive=True
    Close Browser

Poista Kayttaja C
    [Documentation]    Lataa sivun uudelleen, jotta mahdollinen auki jäänyt dialogi ei peitä
    ...    sivua, ja poistaa käyttäjän C tilin Clerkin profiilipaneelista.
    Reload
    Wait For Elements State    h1    visible    timeout=20s
    Poista Tili Sovelluksesta
