*** Settings ***
Documentation    Testijoukko 14: Muokattava tehtävätaulu.
...    Tehtävällä ei ole omaa tilaa, vaan sen tila on sarake (columnId). Jokaisella
...    sarakkeella on yksi kolmesta statuksesta (todo, in-progress tai completed), joka
...    määrää tehtävän päivämäärät: Completed-statuksen sarakkeeseen siirto asettaa
...    valmistumispäivän, ja siirto pois tyhjentää sen. Sarakkeet ovat projektikohtaisia.
...    Testaa rajapinnassa oletussarakkeet, omat sarakkeet, tyhjän taulun, tehtävän
...    sijoittumisen sarakkeisiin, sarakkeiden lisäyksen, järjestyksen, statuksen
...    vaihdon ja poiston sekä tehtävän siirron projektiin, jossa ei ole sarakkeita.
...    Selaimessa testataan tyhjä taulu, sarakkeiden lisäys, muokkaus, poisto ja
...    järjestyksen vaihto painikkeilla ja raahaamalla sekä Completed date -kentän
...    käytettävyys. Jokainen testi, joka muuttaa taulua, luo oman projektinsa.
...    Kattaa testitapaukset TC05-018 - TC05-034. Projektittoman taulun testi TC05-035
...    on testijoukossa 03, koska se ajetaan rekisteröidyllä käyttäjällä B.
...    Esivaatimus: .env-tiedoston testitili on luotu sovellukseen.
Resource    ../resources/yhteiset.robot
Suite Setup    Valmistele Taulutestit
Suite Teardown    Siivoa Taulutestit
Test Setup    Reload


*** Test Cases ***
Oletussarakkeet luodaan projektille
    [Documentation]    TC05-018. Odotettu tulos: kun projekti luodaan arvolla
    ...    columns=default, sen taululla ovat sarakkeet To Do, Doing ja Done tässä
    ...    järjestyksessä statuksilla todo, in-progress ja completed.
    [Tags]    api
    ${projekti_id}=    Luo Projekti Oletussarakkeilla    ${ETULIITE} oletussarakkeet
    Sarakkeiden Jarjestys On    ${projekti_id}    To Do    Doing    Done
    Sarakkeiden Statukset Ovat    ${projekti_id}    todo    in-progress    completed

Omat sarakkeet ja tyhjä taulu projektin luonnissa
    [Documentation]    TC05-019. Odotettu tulos: kun projekti luodaan omilla sarakkeilla,
    ...    taululla ovat annetut sarakkeet annetuilla nimillä, statuksilla ja värillä. Kun
    ...    projekti luodaan tyhjällä listalla (columns=[]), taululla ei ole sarakkeita, ja
    ...    tehtävän luonti siihen palauttaa 409 eikä tehtävää synny.
    [Tags]    api
    ${sarakkeet}=    Evaluate
    ...    [{"name": "Backlog", "category": "todo"}, {"name": "Työn alla", "category": "in-progress", "color": "#123456"}, {"name": "Valmis", "category": "completed"}]
    ${projekti_id}=    Luo Projekti Sarakkeilla    ${ETULIITE} omat sarakkeet    ${sarakkeet}
    Sarakkeiden Jarjestys On    ${projekti_id}    Backlog    Työn alla    Valmis
    Sarakkeiden Statukset Ovat    ${projekti_id}    todo    in-progress    completed
    ${taulu}=    Hae Taulun Sarakkeet    ${projekti_id}
    Should Be Equal    ${taulu}[1][color]    \#123456
    ${tyhja}=    Create List
    ${tyhja_id}=    Luo Projekti Sarakkeilla    ${ETULIITE} tyhjä taulu    ${tyhja}
    ${taulu}=    Hae Taulun Sarakkeet    ${tyhja_id}
    Should Be Empty    ${taulu}
    ${otsikko}=    Set Variable    ${ETULIITE} tehtävä tyhjälle taululle
    ${runko}=    Create Dictionary    title=${otsikko}    projectId=${tyhja_id}
    ${vastaus}=    Tee Kirjautunut Pyynto    POST    /tasks    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    409
    ${lista}=    Tee Kirjautunut Pyynto    GET    /tasks
    Should Not Contain    ${lista.text}    ${otsikko}

Uusi tehtävä menee ensimmäiseen sarakkeeseen ja status ohitetaan
    [Documentation]    TC05-020. Odotettu tulos: tehtävä, jolle ei anneta saraketta, menee
    ...    taulun ensimmäiseen sarakkeeseen (To Do). Pyynnön status=completed ohitetaan,
    ...    joten valmistumispäivää ei aseteta. Vastauksessa ei ole status-kenttää, eikä
    ...    tehtävälistassa ole kenttiä status, category, columnName tai columnColor.
    [Tags]    api
    ${runko}=    Create Dictionary    title=${ETULIITE} statuksen ohitus    projectId=${PROJEKTI_ID}
    ...    status=completed    completedDate=2026-06-10
    ${vastaus}=    Tee Kirjautunut Pyynto    POST    /tasks    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    201
    ${tehtava_id}=    Set Variable    ${vastaus.json()}[_id]
    Dictionary Should Not Contain Key    ${vastaus.json()}    status
    ${tehtava}=    Tehtava On Sarakkeessa    ${tehtava_id}    ${PROJEKTI_ID}    To Do
    Should Be Equal    ${tehtava}[completedDate]    ${None}
    ...    msg=Ohitettu status asetti valmistumispäivän
    ${lista}=    Tee Kirjautunut Pyynto    GET    /tasks
    ${rivit}=    Evaluate    [t for t in $lista.json() if t['_id'] == $tehtava_id]
    Length Should Be    ${rivit}    1
    FOR    ${kentta}    IN    status    category    columnName    columnColor
        Dictionary Should Not Contain Key    ${rivit}[0]    ${kentta}
    END

Completed-sarakkeeseen siirto asettaa ja siirto pois tyhjentää valmistumispäivän
    [Documentation]    TC05-021. Odotettu tulos: kun To Do -sarakkeen tehtävä siirretään
    ...    rajapinnassa Done-sarakkeeseen (columnId), sen valmistumispäiväksi tulee tämä
    ...    päivä. Kun tehtävä siirretään Doing-sarakkeeseen, valmistumispäivä tyhjenee.
    ...    Aloituspäivä säilyy molemmissa siirroissa.
    [Tags]    api
    ${tehtava_id}=    Luo Tehtava Rajapinnalla    ${ETULIITE} valmistuva    startDate=2026-06-01
    ${done}=    Hae Sarakkeen Tunniste    ${PROJEKTI_ID}    Done
    ${vastaus}=    Muokkaa Tehtavaa Rajapinnalla    ${tehtava_id}    columnId=${done}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ${tanaan}=    Evaluate    datetime.date.today().isoformat()    modules=datetime
    ${tehtava}=    Tehtava On Sarakkeessa    ${tehtava_id}    ${PROJEKTI_ID}    Done
    Should Not Be Equal    ${tehtava}[completedDate]    ${None}
    Should Start With    ${tehtava}[completedDate]    ${tanaan}
    Should Start With    ${tehtava}[startDate]    2026-06-01
    ${doing}=    Hae Sarakkeen Tunniste    ${PROJEKTI_ID}    Doing
    ${vastaus}=    Muokkaa Tehtavaa Rajapinnalla    ${tehtava_id}    columnId=${doing}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ${tehtava}=    Tehtava On Sarakkeessa    ${tehtava_id}    ${PROJEKTI_ID}    Doing
    Should Be Equal    ${tehtava}[completedDate]    ${None}
    ...    msg=Valmistumispäivä jäi voimaan, vaikka tehtävä siirrettiin pois Done-sarakkeesta
    Should Start With    ${tehtava}[startDate]    2026-06-01

Toisen projektin sarake hylätään
    [Documentation]    TC05-022. Odotettu tulos: tehtävää ei voi luoda eikä siirtää toisen
    ...    projektin sarakkeeseen, vaan pyyntö hylätään vastauksella 400. Tehtävää ei
    ...    synny, ja siirrettäväksi yritetty tehtävä pysyy omassa sarakkeessaan.
    [Tags]    api
    ${toinen}=    Luo Projekti Oletussarakkeilla    ${ETULIITE} toinen projekti
    ${vieras}=    Hae Sarakkeen Tunniste    ${toinen}    To Do
    ${otsikko}=    Set Variable    ${ETULIITE} väärän projektin sarake
    ${runko}=    Create Dictionary    title=${otsikko}    projectId=${PROJEKTI_ID}
    ...    columnId=${vieras}
    ${vastaus}=    Tee Kirjautunut Pyynto    POST    /tasks    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    400
    ${lista}=    Tee Kirjautunut Pyynto    GET    /tasks
    Should Not Contain    ${lista.text}    ${otsikko}
    ${tehtava_id}=    Luo Tehtava Rajapinnalla    ${ETULIITE} paikallaan pysyvä
    ${vastaus}=    Muokkaa Tehtavaa Rajapinnalla    ${tehtava_id}    columnId=${vieras}
    Should Be Equal As Integers    ${vastaus.status_code}    400
    Tehtava On Sarakkeessa    ${tehtava_id}    ${PROJEKTI_ID}    To Do

Sarakkeen lisäys ja järjestyksen tallennus
    [Documentation]    TC05-023. Odotettu tulos: ilman sijaintia lisätty sarake menee
    ...    statuksensa viimeisen sarakkeen perään, afterColumnId=null lisää sarakkeen
    ...    ensimmäiseksi ja afterColumnId annetun sarakkeen perään. Uusi järjestys
    ...    tallentuu PUT /board-columns/order -pyynnöllä eikä muuta sarakkeiden
    ...    statuksia. Lista, josta puuttuu sarake tai jossa sama sarake on kahdesti,
    ...    hylätään vastauksella 400, eikä järjestys muutu.
    [Tags]    api
    ${projekti_id}=    Luo Projekti Oletussarakkeilla    ${ETULIITE} sarakejärjestys
    Lisaa Sarake Rajapinnalla    ${projekti_id}    Tarkastus    category=in-progress
    Sarakkeiden Jarjestys On    ${projekti_id}    To Do    Doing    Tarkastus    Done
    Lisaa Sarake Rajapinnalla    ${projekti_id}    Ideat    category=todo    afterColumnId=${None}
    Sarakkeiden Jarjestys On    ${projekti_id}    Ideat    To Do    Doing    Tarkastus    Done
    ${done}=    Hae Sarakkeen Tunniste    ${projekti_id}    Done
    Lisaa Sarake Rajapinnalla    ${projekti_id}    Arkisto    category=completed
    ...    afterColumnId=${done}
    Sarakkeiden Jarjestys On    ${projekti_id}    Ideat    To Do    Doing    Tarkastus    Done
    ...    Arkisto
    Sarakkeiden Statukset Ovat    ${projekti_id}    todo    todo    in-progress    in-progress
    ...    completed    completed
    ${sarakkeet}=    Hae Taulun Sarakkeet    ${projekti_id}
    ${kaannetty}=    Evaluate    [s['_id'] for s in reversed($sarakkeet)]
    ${runko}=    Create Dictionary    projectId=${projekti_id}    columnIds=${kaannetty}
    ${vastaus}=    Tee Kirjautunut Pyynto    PUT    /board-columns/order    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    Sarakkeiden Jarjestys On    ${projekti_id}    Arkisto    Done    Tarkastus    Doing    To Do
    ...    Ideat
    Sarakkeiden Statukset Ovat    ${projekti_id}    completed    completed    in-progress
    ...    in-progress    todo    todo
    ${puuttuva}=    Evaluate    $kaannetty[1:]
    ${tupla}=    Evaluate    $kaannetty[:-1] + [$kaannetty[0]]
    FOR    ${lista}    IN    ${puuttuva}    ${tupla}
        ${runko}=    Create Dictionary    projectId=${projekti_id}    columnIds=${lista}
        ${vastaus}=    Tee Kirjautunut Pyynto    PUT    /board-columns/order    ${runko}
        Run Keyword And Continue On Failure
        ...    Should Be Equal As Integers    ${vastaus.status_code}    400
    END
    Sarakkeiden Jarjestys On    ${projekti_id}    Arkisto    Done    Tarkastus    Doing    To Do
    ...    Ideat

Sarakkeen statuksen vaihto päivittää tehtävien päivämäärät
    [Documentation]    TC05-024. Odotettu tulos: kun Doing-sarakkeen status vaihdetaan
    ...    completed-statukseksi, sarakkeen tehtävän valmistumispäiväksi tulee tämä päivä.
    ...    Kun status vaihdetaan takaisin in-progress-statukseksi, valmistumispäivä
    ...    tyhjenee ja aloituspäivä säilyy. Sarakkeen nimen ja värin muutos tallentuu.
    [Tags]    api
    ${projekti_id}=    Luo Projekti Oletussarakkeilla    ${ETULIITE} sarakkeen status
    ${tehtava_id}=    Luo Tehtava Rajapinnalla    ${ETULIITE} statusta vaihtava
    ...    projectId=${projekti_id}    sarake=Doing    startDate=2026-06-01
    ${doing}=    Hae Sarakkeen Tunniste    ${projekti_id}    Doing
    ${tanaan}=    Evaluate    datetime.date.today().isoformat()    modules=datetime
    ${runko}=    Create Dictionary    category=completed
    ${vastaus}=    Tee Kirjautunut Pyynto    PATCH    /board-columns/${doing}    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ${tehtava}=    Tehtava On Sarakkeessa    ${tehtava_id}    ${projekti_id}    Doing
    Should Not Be Equal    ${tehtava}[completedDate]    ${None}
    Should Start With    ${tehtava}[completedDate]    ${tanaan}
    ${runko}=    Create Dictionary    category=in-progress
    ${vastaus}=    Tee Kirjautunut Pyynto    PATCH    /board-columns/${doing}    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ${tehtava}=    Tehtava On Sarakkeessa    ${tehtava_id}    ${projekti_id}    Doing
    Should Be Equal    ${tehtava}[completedDate]    ${None}
    Should Start With    ${tehtava}[startDate]    2026-06-01
    ${runko}=    Create Dictionary    name=Kesken    color=\#334455
    ${vastaus}=    Tee Kirjautunut Pyynto    PATCH    /board-columns/${doing}    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ${sarake}=    Hae Sarake    ${projekti_id}    ${doing}
    Should Be Equal    ${sarake}[name]    Kesken
    Should Be Equal    ${sarake}[color]    \#334455
    Should Be Equal    ${sarake}[category]    in-progress

Sarakkeen poisto siirtää tehtävät toiseen sarakkeeseen
    [Documentation]    TC05-025. Odotettu tulos: sarakkeen, jossa on tehtäviä, poisto
    ...    ilman siirtokohdetta (moveTo), virheellisellä kohteella, samalla sarakkeella tai
    ...    toisen projektin sarakkeella hylätään vastauksella 400, eikä sarake poistu.
    ...    Kun kohteeksi annetaan saman taulun Doing-sarake, Done-sarake poistuu, sen
    ...    tehtävä siirtyy Doing-sarakkeeseen ja valmistumispäivä tyhjenee. Tyhjän
    ...    sarakkeen voi poistaa ilman kohdetta. Taulun ainoan sarakkeen, jossa on
    ...    tehtäviä, poisto palauttaa 409.
    [Tags]    api
    ${projekti_id}=    Luo Projekti Oletussarakkeilla    ${ETULIITE} sarakkeen poisto
    ${tehtava_id}=    Luo Tehtava Rajapinnalla    ${ETULIITE} siirtyvä    projectId=${projekti_id}
    ...    sarake=Done    completedDate=2026-06-10
    ${done}=    Hae Sarakkeen Tunniste    ${projekti_id}    Done
    ${doing}=    Hae Sarakkeen Tunniste    ${projekti_id}    Doing
    ${toinen}=    Luo Projekti Oletussarakkeilla    ${ETULIITE} poiston toinen projekti
    ${vieras}=    Hae Sarakkeen Tunniste    ${toinen}    Doing
    FOR    ${kohde}    IN    ${EMPTY}    ?moveTo=eiolemassa    ?moveTo=${done}    ?moveTo=${vieras}
        ${vastaus}=    Tee Kirjautunut Pyynto    DELETE    /board-columns/${done}${kohde}
        Run Keyword And Continue On Failure
        ...    Should Be Equal As Integers    ${vastaus.status_code}    400
        ...    msg=Poisto ${kohde} palautti ${vastaus.status_code}, odotettiin 400
    END
    Sarakkeiden Jarjestys On    ${projekti_id}    To Do    Doing    Done
    ${vastaus}=    Tee Kirjautunut Pyynto    DELETE    /board-columns/${done}?moveTo=${doing}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    Should Be Equal As Integers    ${vastaus.json()}[movedTaskCount]    1
    Sarakkeiden Jarjestys On    ${projekti_id}    To Do    Doing
    ${tehtava}=    Tehtava On Sarakkeessa    ${tehtava_id}    ${projekti_id}    Doing
    Should Be Equal    ${tehtava}[completedDate]    ${None}
    ${vastaus}=    Tee Kirjautunut Pyynto    DELETE    /board-columns/${vieras}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    Sarakkeiden Jarjestys On    ${toinen}    To Do    Done
    ${ainoa}=    Evaluate    [{"name": "Ainoa", "category": "todo"}]
    ${ainoa_id}=    Luo Projekti Sarakkeilla    ${ETULIITE} yhden sarakkeen projekti    ${ainoa}
    Luo Tehtava Rajapinnalla    ${ETULIITE} ainoan sarakkeen tehtävä    projectId=${ainoa_id}
    ${sarake_id}=    Hae Sarakkeen Tunniste    ${ainoa_id}    Ainoa
    ${vastaus}=    Tee Kirjautunut Pyynto    DELETE    /board-columns/${sarake_id}
    Should Be Equal As Integers    ${vastaus.status_code}    409
    Sarakkeiden Jarjestys On    ${ainoa_id}    Ainoa

Oletussarakkeet voi luoda tyhjälle taululle kerran
    [Documentation]    TC05-026. Odotettu tulos: POST /board-columns/defaults luo tyhjälle
    ...    taululle sarakkeet To Do, Doing ja Done (201). Toinen pyyntö samalle taululle
    ...    palauttaa 409, eikä sarakkeita tule lisää.
    [Tags]    api
    ${tyhja}=    Create List
    ${projekti_id}=    Luo Projekti Sarakkeilla    ${ETULIITE} oletukset tyhjälle    ${tyhja}
    ${runko}=    Create Dictionary    projectId=${projekti_id}
    ${vastaus}=    Tee Kirjautunut Pyynto    POST    /board-columns/defaults    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    201
    Sarakkeiden Jarjestys On    ${projekti_id}    To Do    Doing    Done
    Sarakkeiden Statukset Ovat    ${projekti_id}    todo    in-progress    completed
    ${vastaus}=    Tee Kirjautunut Pyynto    POST    /board-columns/defaults    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    409
    Sarakkeiden Jarjestys On    ${projekti_id}    To Do    Doing    Done

Siirto projektiin ilman sarakkeita estetään
    [Documentation]    TC05-027. Odotettu tulos: tehtävää ei voi siirtää projektiin, jolla ei
    ...    ole sarakkeita (409), ja tehtävä alatehtävineen pysyy lähtöprojektissa. Kun
    ...    kohdeprojektille on luotu oletussarakkeet, siirto onnistuu: tehtävä ja sen
    ...    alatehtävä siirtyvät kohdeprojektiin ja sen saman statuksen sarakkeeseen
    ...    (Doing).
    [Tags]    api
    ${lahto}=    Luo Projekti Oletussarakkeilla    ${ETULIITE} lähtöprojekti
    ${tyhja}=    Create List
    ${kohde}=    Luo Projekti Sarakkeilla    ${ETULIITE} kohdeprojekti    ${tyhja}
    ${paa}=    Luo Tehtava Rajapinnalla    ${ETULIITE} siirtyvä päätehtävä    projectId=${lahto}
    ...    sarake=Doing
    ${ala}=    Luo Tehtava Rajapinnalla    ${ETULIITE} siirtyvä alatehtävä    projectId=${lahto}
    ...    sarake=Doing    parentTaskId=${paa}
    ${vastaus}=    Muokkaa Tehtavaa Rajapinnalla    ${paa}    projectId=${kohde}
    Should Be Equal As Integers    ${vastaus.status_code}    409
    Tehtava On Sarakkeessa    ${paa}    ${lahto}    Doing
    Tehtava On Sarakkeessa    ${ala}    ${lahto}    Doing
    ${runko}=    Create Dictionary    projectId=${kohde}
    ${vastaus}=    Tee Kirjautunut Pyynto    POST    /board-columns/defaults    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    201
    ${vastaus}=    Muokkaa Tehtavaa Rajapinnalla    ${paa}    projectId=${kohde}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ${tehtava}=    Tehtava On Sarakkeessa    ${paa}    ${kohde}    Doing
    Should Be Equal    ${tehtava}[projectId]    ${kohde}
    ${alatehtava}=    Tehtava On Sarakkeessa    ${ala}    ${kohde}    Doing
    Should Be Equal    ${alatehtava}[projectId]    ${kohde}

Tyhjälle taululle voi luoda oletussarakkeet
    [Documentation]    TC05-028. Odotettu tulos: projektin, jolla ei ole sarakkeita,
    ...    Tasks-sivulla näkyy "No columns yet", ja "+ New task" ei ole käytössä. "Use
    ...    default columns" luo taululle sarakkeet To Do, Doing ja Done, minkä jälkeen
    ...    "+ New task" on käytössä.
    [Tags]    selain
    ${tyhja}=    Create List
    ${projekti_id}=    Luo Projekti Sarakkeilla    ${ETULIITE} tyhjä selaintaulu    ${tyhja}
    Avaa Projektin Taulu    ${projekti_id}
    Wait For Elements State    .tasks-board-empty    visible    timeout=10s
    Get Text    .tasks-board-empty    contains    No columns yet
    Get Element States    .tasks-create-button    contains    disabled
    Click    .tasks-default-columns-button
    Wait For Elements State    .tasks-board-empty    detached    timeout=10s
    Taulun Otsikot Ovat    To Do    Doing    Done
    Get Element States    .tasks-create-button    contains    enabled
    Sarakkeiden Jarjestys On    ${projekti_id}    To Do    Doing    Done

Sarakkeen lisäys Manage columns -ikkunasta
    [Documentation]    TC05-029. Odotettu tulos: Manage columns -ikkunassa on osio jokaiselle
    ...    statukselle kuvauksineen. In progress -statuksen "+ Add column" avaa uuden
    ...    sarakkeen lomakkeen, jossa status on In progress. Tallennettu sarake näkyy
    ...    taululla statuksensa viimeisen sarakkeen perässä, ja rajapinnassa sillä on
    ...    annettu nimi, väri ja status.
    [Tags]    selain
    ${projekti_id}=    Luo Projekti Oletussarakkeilla    ${ETULIITE} sarakkeen lisäys
    Avaa Projektin Taulu    ${projekti_id}
    Click    .task-board-manage-columns
    Wait For Elements State    role=dialog >> text="Manage columns"    visible    timeout=5s
    Get Element Count    role=dialog >> .board-column-group-description    ==    3
    Click    button[aria-label="Add column to In progress status"]
    Wait For Elements State    id=board-column-name    visible    timeout=5s
    Get Text    role=dialog >> .board-column-dialog-hint    contains    In progress
    Fill Text    id=board-column-name    Tarkastus
    Fill Text    id=board-column-color    \#aa5500
    Click    .board-column-dialog-save
    Wait For Elements State    .task-column-header h3:text-is("Tarkastus")    visible    timeout=10s
    Sulje Dialogit
    Taulun Otsikot Ovat    To Do    Doing    Tarkastus    Done
    Get Attribute    ${SARAKE.format("Tarkastus")}    data-column-category    ==    in-progress
    ${sarake_id}=    Hae Sarakkeen Tunniste    ${projekti_id}    Tarkastus
    ${sarake}=    Hae Sarake    ${projekti_id}    ${sarake_id}
    Should Be Equal    ${sarake}[color]    \#aa5500
    Should Be Equal    ${sarake}[category]    in-progress

Sarakkeen nimen ja värin muokkaus
    [Documentation]    TC05-030. Odotettu tulos: sarakkeen ⋯-painike avaa sarakkeen
    ...    asetukset. Muutettu nimi näkyy taululla heti ja sivun päivityksen jälkeen, ja
    ...    rajapinnassa sarakkeella on uusi nimi ja väri.
    [Tags]    selain
    ${projekti_id}=    Luo Projekti Oletussarakkeilla    ${ETULIITE} sarakkeen muokkaus
    ${sarake_id}=    Hae Sarakkeen Tunniste    ${projekti_id}    Doing
    Avaa Projektin Taulu    ${projekti_id}
    Click    button[aria-label="Settings for column Doing"]
    Wait For Elements State    id=board-column-name    visible    timeout=5s
    Fill Text    id=board-column-name    Kesken
    Fill Text    id=board-column-color    \#334455
    Click    .board-column-dialog-save
    Wait For Elements State    role=dialog    detached    timeout=10s
    Wait For Elements State    .task-column-header h3:text-is("Kesken")    visible    timeout=10s
    Avaa Projektin Taulu    ${projekti_id}
    Taulun Otsikot Ovat    To Do    Kesken    Done
    ${sarake}=    Hae Sarake    ${projekti_id}    ${sarake_id}
    Should Be Equal    ${sarake}[name]    Kesken
    Should Be Equal    ${sarake}[color]    \#334455

Sarakkeen poisto siirtää tehtävät valittuun sarakkeeseen
    [Documentation]    TC05-031. Odotettu tulos: kun Done-sarakkeen asetuksista valitaan
    ...    Delete column ja tehtävien siirtokohteeksi Doing, Done-sarake poistuu taululta,
    ...    sen tehtävä näkyy Doing-sarakkeessa, ja rajapinnassa tehtävä on Doing-
    ...    sarakkeessa ilman valmistumispäivää. Taulu ilmoittaa, ettei sillä ole enää
    ...    Completed-statuksen saraketta.
    [Tags]    selain
    ${projekti_id}=    Luo Projekti Oletussarakkeilla    ${ETULIITE} sarakkeen poisto selaimessa
    ${otsikko}=    Set Variable    ${ETULIITE} poistettavan sarakkeen tehtävä
    ${tehtava_id}=    Luo Tehtava Rajapinnalla    ${otsikko}    projectId=${projekti_id}
    ...    sarake=Done    completedDate=2026-06-10
    Avaa Projektin Taulu    ${projekti_id}
    Click    button[aria-label="Settings for column Done"]
    Click    .board-column-dialog-delete
    Wait For Elements State    id=board-column-delete-target    visible    timeout=5s
    Select Options By    id=board-column-delete-target    label    Doing
    Click    role=dialog >> .delete-dialog-confirm
    Wait For Elements State    .task-column-header h3:text-is("Done")    detached    timeout=10s
    Wait For Elements State    ${SARAKE.format("Doing")} >> ${KORTTI}:has(h3:text-is("${otsikko}"))
    ...    visible    timeout=10s
    Get Text    .tasks-board-notice    contains    Completed status
    Taulun Otsikot Ovat    To Do    Doing
    ${tehtava}=    Tehtava On Sarakkeessa    ${tehtava_id}    ${projekti_id}    Doing
    Should Be Equal    ${tehtava}[completedDate]    ${None}

Sarakkeiden järjestys Move left- ja Move right -painikkeilla
    [Documentation]    TC05-032. Odotettu tulos: Doing-sarakkeen Move left siirtää sen
    ...    ensimmäiseksi, ja To Do -sarakkeen Move right siirtää sen viimeiseksi. Uusi
    ...    järjestys Doing, Done, To Do säilyy sivun päivityksen jälkeen ja rajapinnassa,
    ...    eikä sarakkeiden status muutu.
    [Tags]    selain
    ${projekti_id}=    Luo Projekti Oletussarakkeilla    ${ETULIITE} siirtopainikkeet
    Avaa Projektin Taulu    ${projekti_id}
    Click    button[aria-label="Settings for column Doing"]
    Click    role=dialog >> button >> text="Move left"
    Wait Until Keyword Succeeds    10s    0.5s
    ...    Sarakkeiden Jarjestys On    ${projekti_id}    Doing    To Do    Done
    Sulje Dialogit
    Click    button[aria-label="Settings for column To Do"]
    Click    role=dialog >> button >> text="Move right"
    Wait Until Keyword Succeeds    10s    0.5s
    ...    Sarakkeiden Jarjestys On    ${projekti_id}    Doing    Done    To Do
    Sulje Dialogit
    Avaa Projektin Taulu    ${projekti_id}
    Taulun Otsikot Ovat    Doing    Done    To Do
    Sarakkeiden Statukset Ovat    ${projekti_id}    in-progress    completed    todo

Sarakkeiden järjestys raahaamalla otsikosta
    [Documentation]    TC05-033. Odotettu tulos: kun Done-sarake raahataan otsikostaan To Do
    ...    -sarakkeen kohdalle, Done siirtyy To Do -sarakkeen paikalle ensimmäiseksi.
    ...    Järjestys Done, To Do, Doing säilyy sivun päivityksen jälkeen ja rajapinnassa,
    ...    eikä sarakkeiden status muutu. Raahaus tehdään selaimen omilla
    ...    raahaustapahtumilla, koska taulu käyttää HTML5-raahausta.
    [Tags]    selain
    ${projekti_id}=    Luo Projekti Oletussarakkeilla    ${ETULIITE} sarakeraahaus
    Avaa Projektin Taulu    ${projekti_id}
    Raahaa Sarake Sarakkeen Kohdalle    Done    To Do
    Wait Until Keyword Succeeds    10s    0.5s
    ...    Sarakkeiden Jarjestys On    ${projekti_id}    Done    To Do    Doing
    Avaa Projektin Taulu    ${projekti_id}
    Taulun Otsikot Ovat    Done    To Do    Doing
    Sarakkeiden Statukset Ovat    ${projekti_id}    completed    todo    in-progress

Completed date on käytössä vain Completed-statuksen sarakkeessa
    [Documentation]    TC05-034. Odotettu tulos: uuden tehtävän lomakkeessa Completed date
    ...    -kenttä ei ole käytössä, kun Status-valikosta on valittu To Do tai Doing, ja on
    ...    käytössä, kun valittuna on Completed-statuksen sarake Done.
    [Tags]    selain
    Avaa Projektin Taulu    ${PROJEKTI_ID}
    Click    .tasks-create-button
    Wait For Elements State    ${KENTTA_TILA}    visible    timeout=5s
    Select Options By    ${KENTTA_TILA}    label    To Do
    Get Element States    ${KENTTA_VALMISTUMISPAIVA}    contains    disabled
    Select Options By    ${KENTTA_TILA}    label    Doing
    Get Element States    ${KENTTA_VALMISTUMISPAIVA}    contains    disabled
    Select Options By    ${KENTTA_TILA}    label    Done
    Get Element States    ${KENTTA_VALMISTUMISPAIVA}    contains    enabled
    Select Options By    ${KENTTA_TILA}    label    To Do
    Get Element States    ${KENTTA_VALMISTUMISPAIVA}    contains    disabled
    Click    .task-form-actions >> text="Cancel"


*** Keywords ***
Valmistele Taulutestit
    [Documentation]    Kirjautuu testitunnuksella, luo ajolle satunnaisen etuliitteen ja
    ...    oletussarakkeilla testiprojektin, jota taulua muuttamattomat testit käyttävät.
    Avaa Selain
    Avaa Uusi Istunto
    Kirjaudu Sisaan
    ${tunniste}=    Generate Random String    6    [LOWER][NUMBERS]
    Set Suite Variable    ${ETULIITE}    Robot ${tunniste}
    ${projekti_id}=    Luo Projekti Oletussarakkeilla    ${ETULIITE} tauluprojekti
    Set Suite Variable    ${PROJEKTI_ID}    ${projekti_id}
    Set Suite Variable    ${KORTTI}    .task-item
    Set Suite Variable    ${SARAKE}    .task-column:has(.task-column-header h3:text-is("{}"))
    Set Suite Variable    ${KENTTA_TILA}    id=task-form-status
    Set Suite Variable    ${KENTTA_VALMISTUMISPAIVA}
    ...    .task-form-grid label:has-text("Completed date") input

Luo Projekti Sarakkeilla
    [Documentation]    Luo projektin annetuilla sarakkeilla (lista sarakkeita tai tyhjä
    ...    lista) ja palauttaa sen tunnisteen.
    [Arguments]    ${nimi}    ${sarakkeet}
    ${runko}=    Create Dictionary    name=${nimi}    columns=${sarakkeet}
    ${vastaus}=    Tee Kirjautunut Pyynto    POST    /projects    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    201
    ...    msg=Projektin luonti palautti ${vastaus.status_code}: ${vastaus.text}
    RETURN    ${vastaus.json()}[_id]

Lisaa Sarake Rajapinnalla
    [Documentation]    Lisää taululle sarakkeen rajapinnan kautta ja palauttaa sen
    ...    tunnisteen. Status (category) ja sijainti (afterColumnId) annetaan lisäkenttinä.
    [Arguments]    ${projekti_id}    ${nimi}    &{kentat}
    ${runko}=    Create Dictionary    projectId=${projekti_id}    name=${nimi}    color=\#aa5500
    ...    &{kentat}
    ${vastaus}=    Tee Kirjautunut Pyynto    POST    /board-columns    ${runko}
    Should Be Equal As Integers    ${vastaus.status_code}    201
    ...    msg=Sarakkeen lisäys palautti ${vastaus.status_code}: ${vastaus.text}
    RETURN    ${vastaus.json()}[_id]

Hae Sarake
    [Documentation]    Palauttaa taulun sarakkeen tiedot sen tunnisteen perusteella.
    [Arguments]    ${projekti_id}    ${sarake_id}
    ${sarakkeet}=    Hae Taulun Sarakkeet    ${projekti_id}
    ${loydetyt}=    Evaluate    [s for s in $sarakkeet if s['_id'] == $sarake_id]
    Length Should Be    ${loydetyt}    1    msg=Saraketta ${sarake_id} ei löytynyt taululta
    RETURN    ${loydetyt}[0]

Sarakkeiden Jarjestys On
    [Documentation]    Tarkistaa rajapinnasta, että taulun sarakkeet ovat annetussa
    ...    järjestyksessä.
    [Arguments]    ${projekti_id}    @{odotetut}
    ${sarakkeet}=    Hae Taulun Sarakkeet    ${projekti_id}
    ${nimet}=    Evaluate    [s['name'] for s in $sarakkeet]
    Should Be Equal    ${nimet}    ${odotetut}    msg=Sarakkeiden järjestys on ${nimet}

Sarakkeiden Statukset Ovat
    [Documentation]    Tarkistaa rajapinnasta taulun sarakkeiden statukset (category)
    ...    sarakkeiden järjestyksessä.
    [Arguments]    ${projekti_id}    @{odotetut}
    ${sarakkeet}=    Hae Taulun Sarakkeet    ${projekti_id}
    ${statukset}=    Evaluate    [s['category'] for s in $sarakkeet]
    Should Be Equal    ${statukset}    ${odotetut}    msg=Sarakkeiden statukset ovat ${statukset}

Muokkaa Tehtavaa Rajapinnalla
    [Documentation]    Muokkaa tehtävää rajapinnassa kuten sovelluksen lomake: lähettää
    ...    tehtävän nykyiset kentät annetuilla muutoksilla (esim. columnId tai projectId),
    ...    koska muokkaus korvaa koko tehtävän. Nykyistä saraketta ei lähetetä, jotta
    ...    tehtävä pysyy sarakkeessaan tai siirtyy uudessa projektissa saman statuksen
    ...    sarakkeeseen, ellei saraketta anneta. Palauttaa vastauksen.
    [Arguments]    ${tehtava_id}    &{muutokset}
    ${nykyinen}=    Tee Kirjautunut Pyynto    GET    /tasks/${tehtava_id}
    Should Be Equal As Integers    ${nykyinen.status_code}    200
    ${tiedot}=    Set Variable    ${nykyinen.json()}
    ${runko}=    Evaluate
    ...    {k: $tiedot.get(k) for k in ('title', 'description', 'priority', 'projectId', 'parentTaskId', 'startDate', 'completedDate', 'dueDate', 'estimatedMinutes')}
    Set To Dictionary    ${runko}    &{muutokset}
    ${vastaus}=    Tee Kirjautunut Pyynto    PATCH    /tasks/${tehtava_id}    ${runko}
    RETURN    ${vastaus}

Avaa Projektin Taulu
    [Documentation]    Lataa sivun uudelleen, jotta rajapinnassa luodut projektit ja
    ...    sarakkeet näkyvät, avaa Tasks-sivun ja valitsee annetun projektin.
    [Arguments]    ${projekti_id}
    Reload
    Click    .sidebar-item >> text="Tasks"
    Wait For Elements State    h1 >> text="Tasks"    visible    timeout=10s
    Select Options By    id=tasks-project    value    ${projekti_id}
    Wait For Elements State    .task-board, .tasks-board-empty    visible    timeout=10s

Taulun Otsikot Ovat
    [Documentation]    Tarkistaa, että taulun sarakkeiden otsikot näkyvät annetussa
    ...    järjestyksessä.
    [Arguments]    @{odotetut}
    ${otsikot}=    Evaluate JavaScript    ${None}
    ...    () => [...document.querySelectorAll('.task-column .task-column-header h3')].map(h => h.textContent.trim())
    Should Be Equal    ${otsikot}    ${odotetut}    msg=Taululla näkyvät sarakkeet ${otsikot}

Sulje Dialogit
    [Documentation]    Sulkee auki olevat sarakeikkunat Escapella. Manage columns -ikkunasta
    ...    avattu sarakeikkuna palaa sulkeutuessaan Manage columns -ikkunaan, joten
    ...    Escapea painetaan, kunnes yhtään ikkunaa ei ole auki.
    FOR    ${i}    IN RANGE    4
        ${auki}=    Get Element Count    role=dialog
        IF    ${auki} == 0    BREAK
        Keyboard Key    press    Escape
        Sleep    0.3s
    END
    Get Element Count    role=dialog    ==    0

Raahaa Sarake Sarakkeen Kohdalle
    [Documentation]    Raahaa sarakkeen otsikosta toisen sarakkeen kohdalle lähettämällä
    ...    samat HTML5-raahaustapahtumat kuin selain oikeassa raahauksessa: dragstart
    ...    lähdesarakkeen otsikolle, dragover ja drop kohdesarakkeelle sekä dragend
    ...    otsikolle. Tapahtumien välissä on lyhyt tauko, jotta sovellus ehtii käsitellä
    ...    ne.
    [Arguments]    ${lahde}    ${kohde}
    ${tulos}=    Evaluate JavaScript    ${None}
    ...    async () => {
    ...        const tauko = () => new Promise(r => setTimeout(r, 200));
    ...        const sarake = nimi => [...document.querySelectorAll('.task-column')]
    ...            .find(s => s.querySelector('.task-column-header h3')?.textContent.trim() === nimi);
    ...        const lahde = sarake('${lahde}');
    ...        const kohde = sarake('${kohde}');
    ...        if (!lahde || !kohde) return 'ei löytynyt';
    ...        const otsikko = lahde.querySelector('.task-column-header');
    ...        const siirto = new DataTransfer();
    ...        otsikko.dispatchEvent(new DragEvent('dragstart', { bubbles: true, cancelable: true, dataTransfer: siirto }));
    ...        await tauko();
    ...        kohde.dispatchEvent(new DragEvent('dragover', { bubbles: true, cancelable: true, dataTransfer: siirto }));
    ...        await tauko();
    ...        kohde.dispatchEvent(new DragEvent('drop', { bubbles: true, cancelable: true, dataTransfer: siirto }));
    ...        await tauko();
    ...        otsikko.dispatchEvent(new DragEvent('dragend', { bubbles: true, cancelable: true, dataTransfer: siirto }));
    ...        return 'ok';
    ...    }
    Should Be Equal    ${tulos}    ok    msg=Raahattavaa tai kohdesaraketta ei löytynyt

Siivoa Taulutestit
    [Documentation]    Poistaa tämän ajon projektit (nimi alkaa ajon etuliitteellä)
    ...    tehtävineen. Projektin poisto poistaa myös sen sarakkeet.
    ${vastaus}=    Tee Kirjautunut Pyynto    GET    /projects
    FOR    ${projekti}    IN    @{vastaus.json()}
        IF    $projekti['name'].startswith($ETULIITE)
            Poista Projekti Tehtavineen    ${projekti}[_id]
        END
    END
    Close Browser
