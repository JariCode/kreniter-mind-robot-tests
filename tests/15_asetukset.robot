*** Settings ***
Documentation    Testijoukko 15: Asetukset.
...    Testaa Settings-sivun: teeman vaihdon ja säilymisen, asetusten rajapinnan
...    osittaiset muutokset ja validoinnin, AI Assistantin ominaisuuksien valinnat ja
...    niiden estot backendissä, äänen valinnan, About-osion, kalenterin ja Filesin
...    tietokantaan tallentuvat näkymävalinnat sekä omien tietojen latauksen ja
...    poiston, käyttäjien eristyksen ja datareittien pyyntörajan.
...    Teema-, AI- ja näkymätestit käyttävät vakiotestitiliä (käyttäjä A), ja
...    oletukset palautetaan jokaisen testin jälkeen: tumma teema, kaikki
...    AI-ominaisuudet päällä, ääni cedar, kalenterin kuukausinäkymä ja tyhjä
...    Filesin projektivalinta. Datan lataus- ja poistotestit käyttävät vain
...    rekisteröityä käyttäjää C, jonka tili poistetaan lopuksi. Vakiotestitilin
...    dataa ei poisteta koskaan.
...    Datatestit TC15-014 - TC15-018 ajetaan tässä järjestyksessä: TC15-017 käyttää
...    TC15-014:n latausta ja TC15-016:n tuloksia, ja TC15-018 käyttää loput
...    käyttäjän C datapyynnöistä.
...    Tagilla ai merkityt testit tekevät oikean OpenAI-kutsun ja maksavat.
...    Kattaa testitapaukset TC15-001 - TC15-022.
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


*** Test Cases ***
Settings-painike avaa asetussivun
    [Documentation]    TC15-001. Odotettu tulos: sivupalkin Settings avaa asetussivun,
    ...    jonka ainoa pääotsikko on Settings (ei Dashboard). Sivupalkin aktiivinen kohta
    ...    on Settings. Sivulla ovat osiot Appearance, Notifications, AI, Data ja About,
    ...    ja Notifications-osiossa lukee Coming soon.
    [Tags]    selain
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
    Get Text    id=settings-notifications    contains    Coming soon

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
    [Documentation]    TC15-006. Odotettu tulos: AI-osion kolme valintaruutua (Use the
    ...    calendar, Control the timer, Generate images) ovat oletuksena päällä. Kun ne
    ...    otetaan pois, valinnat tallentuvat rajapintaan ja säilyvät sivun
    ...    uudelleenlatauksessa. Lopuksi kaikki ominaisuudet palautetaan päälle.
    [Tags]    selain
    Vaihda Kayttajaan    A
    Mene Asetuksiin
    FOR    ${ruutu}    IN    @{AI_RUUDUT}
        Get Checkbox State    id=${ruutu}    ==    checked
    END
    FOR    ${ruutu}    IN    @{AI_RUUDUT}
        Uncheck Checkbox    id=${ruutu}
    END
    Odota Asetusta    s['ai']['assistant']['capabilities']['calendar']    ${False}
    Odota Asetusta    s['ai']['assistant']['capabilities']['timer']    ${False}
    Odota Asetusta    s['ai']['assistant']['capabilities']['imageGeneration']    ${False}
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
    ...    kenttiä userId, clerkId tai __v. Kuluttaa yhden käyttäjän C datapyynnöistä.
    [Tags]    selain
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
    ${d}=    Set Variable    ${data}[data]
    Should Be Equal    ${d}[projects][0][name]    ${C_PROJEKTIN_NIMI}
    Length Should Be    ${d}[projects]    1
    Length Should Be    ${d}[tasks]    1
    Length Should Be    ${d}[notes]    1
    Length Should Be    ${d}[timeEntries]    1
    Length Should Be    ${d}[folders]    2
    Length Should Be    ${d}[calendarEvents]    1
    Length Should Be    ${d}[aiConversations]    1
    Length Should Be    ${d}[activeTimers]    1
    Should Contain    ${d}[aiConversations][0]    aiMessages
    ${polut}=    Evaluate    sorted(f.get('exportPath') for f in $d['files'])
    ${odotetut_polut}=    Evaluate    sorted([$projektipolku, $projektiton])
    Should Be Equal    ${polut}    ${odotetut_polut}

Poistodialogi näyttää määrät ja peruutus ei poista mitään
    [Documentation]    TC15-015. Odotettu tulos: Delete all app data avaa dialogin, jonka
    ...    listassa on jokainen käyttäjän C sisältötyyppi, jota on vähintään yksi, samalla
    ...    määrällä kuin GET /data/summary palauttaa. Cancel, Escape ja taustan klikkaus
    ...    sulkevat dialogin, eikä mitään poisteta. Dialogin avaus ei kuluta datareittien
    ...    pyyntörajaa.
    [Tags]    selain
    Vaihda Kayttajaan    C
    ${ennen}=    Hae Yhteenveto
    ${odotetut}=    Evaluate
    ...    [f"{i['label']}: {i['count']}" for i in $ennen['items'] if i['kind'] == 'content' and i['count'] > 0]
    Should Not Be Empty    ${odotetut}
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
    ...    Tili säilyy samalla tunnisteella, ja asetukset (vaalea teema ja ääni marin)
    ...    säilyvät. Uudelleen avattu dialogi kertoo, ettei tallennettua sisältöä ole.
    ...    Kuluttaa yhden käyttäjän C datapyynnöistä. Ennen poistoa tallennetaan
    ...    käyttäjän A yhteenveto eristystestiä (TC15-017) varten.
    [Tags]    selain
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
    Mene Asetuksiin
    Avaa Poistodialogi
    Get Text    id=settings-data-delete-empty    ==    You have no saved content.
    Get Element Count    id=settings-data-delete-list    ==    0
    Click    id=settings-data-delete-cancel
    Wait For Elements State    id=settings-data-delete-dialog    detached    timeout=5s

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
    Should Not Contain    ${vastaus}[assistantMessage]    image    msg=AI loi kuvan, vaikka kuvat ovat pois päältä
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


*** Keywords ***
Valmistele Asetustestit
    [Documentation]    Kirjaa käyttäjän A sisään, palauttaa hänen asetuksensa ja
    ...    näkymävalintansa oletuksiin ja luo hänelle projektin ja tehtävän
    ...    eristystestiä varten. Rekisteröi käyttäjän C toiseen selainistuntoon ja luo
    ...    hänelle dataa jokaisesta päätyypistä: projekti oletussarakkeilla, tehtävä,
    ...    muistiinpano, aikakirjaus, kansio ja alikansio, tiedosto alikansiossa ja
    ...    projektiton tiedosto, kalenterimerkintä, AI-keskustelu (ei OpenAI-kutsua) ja
    ...    käynnissä oleva ajastin.
    ${tunniste}=    Generate Random String    6    [LOWER][NUMBERS]
    Set Suite Variable    ${ETULIITE}    Robot ${tunniste}
    Set Suite Variable    ${TIEDOSTOKANSIO}    ${TEMPDIR}${/}kreniter-robot-asetukset-${tunniste}
    Create Directory    ${TIEDOSTOKANSIO}
    ${keskustelut}=    Create List
    Set Suite Variable    ${LUODUT_KESKUSTELUT}    ${keskustelut}
    ${ruudut}=    Create List    settings-ai-calendar    settings-ai-timer    settings-ai-image-generation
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
    [Documentation]    Tarkistaa, että asetusten kaikki kolme AI-ominaisuutta ovat annetussa
    ...    tilassa.
    [Arguments]    ${asetukset}    ${tila}
    FOR    ${ominaisuus}    IN    calendar    timer    imageGeneration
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
    ...    palauttaa vastauksen sisällön.
    [Arguments]    ${keskustelu_id}    ${viesti}
    ${runko}=    Create Dictionary    content=${viesti}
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
