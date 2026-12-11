*** Settings ***
Documentation    Testijoukko 6: Tehtävät ja alatehtävät.
...    Testaa tehtävien luonnin, muokkauksen, tilan (sarakkeen) vaihdon valikosta ja
...    raahaamalla,
...    tilan ja päivämäärien yhtenäisyyden, alatehtävät, päätehtävän poiston,
...    kirjatun ajan poiston tehtävän mukana sekä projektivalinnan säilymisen
...    selaimessa kuten oikea käyttäjä.
...    Kattaa testitapaukset TC05-001, TC05-002, TC05-004 - TC05-011 ja
...    TC05-014 - TC05-017.
...    Tehtävän tila on sen sarake. Testiprojekti luodaan oletussarakkeilla To Do
...    (todo), Doing (in-progress) ja Done (completed).
...    Esivaatimus: .env-tiedoston testitili on luotu sovellukseen.
Resource    ../resources/yhteiset.robot
Suite Setup    Valmistele Tehtavatestit
Suite Teardown    Siivoa Tehtavatestit
Test Setup    Mene Testiprojektin Tehtaviin


*** Test Cases ***
Tehtävän luonti lomakkeella onnistuu
    [Documentation]    TC05-001. Odotettu tulos: lomakkeella luotu tehtävä näkyy listassa
    ...    annetulla otsikolla, taulun ensimmäisessä sarakkeessa (To Do) ja prioriteetilla
    ...    high.
    [Tags]    selain
    ${otsikko}=    Set Variable    ${ETULIITE} luonti
    Avaa Tehtavalomake
    Fill Text    ${KENTTA_OTSIKKO}    ${otsikko}
    Select Options By    ${KENTTA_PRIORITEETTI}    value    high
    Fill Text    ${KENTTA_KUVAUS}    Robotin luoma tehtävä
    Click    ${TALLENNA}
    Wait For Elements State    ${KORTTI}:has(h3:text-is("${otsikko}"))    visible    timeout=10s
    Get Element Count    ${SARAKE.format("To Do")} >> ${KORTTI}:has(h3:text-is("${otsikko}"))    ==    1
    Get Element Count    ${KORTTI}:has(h3:text-is("${otsikko}")) >> .task-priority.high    ==    1
    Get Text    ${KORTTI}:has(h3:text-is("${otsikko}")) >> .task-description    ==    Robotin luoma tehtävä

Tehtävää ei voi luoda ilman otsikkoa
    [Documentation]    TC05-002. Odotettu tulos: tyhjällä otsikolla lomaketta ei lähetetä,
    ...    eikä listaan tule uutta tehtävää.
    [Tags]    selain
    ${ennen}=    Get Element Count    ${KORTTI}
    Avaa Tehtavalomake
    Click    ${TALLENNA}
    Get Element Count    ${KORTTI}    ==    ${ennen}
    Click    .task-form-actions >> text="Cancel"

Tehtävän tilan vaihto tallentuu
    [Documentation]    TC05-004. Odotettu tulos: kun kortin tilavalikosta valitaan sarake
    ...    Doing, kortti siirtyy heti Doing-sarakkeeseen, pysyy siellä sivun päivityksen
    ...    jälkeen, ja tehtävän sarake on Doing myös rajapinnassa.
    [Tags]    selain
    ${otsikko}=    Set Variable    ${ETULIITE} tilan vaihto
    ${tehtava_id}=    Luo Tehtava Rajapinnalla    ${otsikko}
    Reload
    Mene Testiprojektin Tehtaviin
    ${kortti}=    Set Variable    ${KORTTI}:has(h3:text-is("${otsikko}"))
    Select Options By    select[aria-label="Change status for ${otsikko}"]    label    Doing
    Wait For Elements State    ${SARAKE.format("Doing")} >> ${kortti}    visible    timeout=10s
    Reload
    Mene Testiprojektin Tehtaviin
    Get Element Count    ${SARAKE.format("Doing")} >> ${kortti}    ==    1
    Tehtava On Sarakkeessa    ${tehtava_id}    ${PROJEKTI_ID}    Doing

Tehtävän muokkaus tallentuu
    [Documentation]    TC05-005. Odotettu tulos: muokkausikkunassa muutettu otsikko näkyy
    ...    listassa ja säilyy sivun päivityksen jälkeen.
    [Tags]    selain
    ${vanha}=    Set Variable    ${ETULIITE} muokattava
    ${uusi}=    Set Variable    ${ETULIITE} muokattu
    Luo Tehtava Rajapinnalla    ${vanha}
    Reload
    Mene Testiprojektin Tehtaviin
    Click    ${KORTTI}:has(h3:text-is("${vanha}")) >> button >> text="Edit"
    Wait For Elements State    role=dialog >> text="Edit task"    visible    timeout=5s
    Fill Text    ${KENTTA_OTSIKKO}    ${uusi}
    Click    ${TALLENNA}
    Wait For Elements State    ${KORTTI}:has(h3:text-is("${uusi}"))    visible    timeout=10s
    Reload
    Mene Testiprojektin Tehtaviin
    Get Element Count    ${KORTTI}:has(h3:text-is("${uusi}"))    ==    1
    Get Element Count    ${KORTTI}:has(h3:text-is("${vanha}"))    ==    0

Muokkausikkuna sulkeutuu Escapella
    [Documentation]    TC05-006. Odotettu tulos: Escape sulkee muokkausikkunan, eikä
    ...    tehtävään tehty muutos tallennu.
    [Tags]    selain
    ${otsikko}=    Set Variable    ${ETULIITE} escape
    Luo Tehtava Rajapinnalla    ${otsikko}
    Reload
    Mene Testiprojektin Tehtaviin
    Click    ${KORTTI}:has(h3:text-is("${otsikko}")) >> button >> text="Edit"
    Wait For Elements State    role=dialog >> text="Edit task"    visible    timeout=5s
    Fill Text    ${KENTTA_OTSIKKO}    ${otsikko} ei saa tallentua
    Keyboard Key    press    Escape
    Wait For Elements State    role=dialog    detached    timeout=5s
    Get Element Count    ${KORTTI}:has(h3:text-is("${otsikko}"))    ==    1

Alatehtävän luonti onnistuu
    [Documentation]    TC05-007. Odotettu tulos: lomakkeella luotu alatehtävä näyttää
    ...    päätehtävänsä nimen kortissa.
    [Tags]    selain
    ${paa}=    Set Variable    ${ETULIITE} päätehtävä
    ${ala}=    Set Variable    ${ETULIITE} alatehtävä
    Luo Tehtava Rajapinnalla    ${paa}
    Reload
    Mene Testiprojektin Tehtaviin
    Avaa Tehtavalomake
    Fill Text    ${KENTTA_OTSIKKO}    ${ala}
    Select Options By    ${KENTTA_PAATEHTAVA}    label    ${paa}
    Click    ${TALLENNA}
    Wait For Elements State    ${KORTTI}:has(h3:text-is("${ala}"))    visible    timeout=10s
    Get Text    ${KORTTI}:has(h3:text-is("${ala}")) >> .task-meta    contains    Parent: ${paa}

Päätehtävän poisto varoittaa ja irrottaa alatehtävät
    [Documentation]    TC05-008. Odotettu tulos: poistodialogi kertoo, että alatehtävästä
    ...    tulee tehtävä ilman päätehtävää. Poiston jälkeen alatehtävä säilyy ilman
    ...    päätehtävää.
    [Tags]    selain
    ${paa}=    Set Variable    ${ETULIITE} poistettava pää
    ${ala}=    Set Variable    ${ETULIITE} irtoava ala
    ${paa_id}=    Luo Tehtava Rajapinnalla    ${paa}
    Luo Tehtava Rajapinnalla    ${ala}    parentTaskId=${paa_id}
    Reload
    Mene Testiprojektin Tehtaviin
    Click    ${KORTTI}:has(h3:text-is("${paa}")) >> button >> text="Delete"
    Wait For Elements State    role=dialog >> text="Delete task?"    visible    timeout=10s
    Wait For Elements State    role=dialog >> text=/without a parent/    visible    timeout=10s
    Get Text    role=dialog    contains    ${ala}
    Click    role=dialog >> button >> text="Delete task"
    Wait For Elements State    ${KORTTI}:has(h3:text-is("${paa}"))    detached    timeout=10s
    Reload
    Mene Testiprojektin Tehtaviin
    Get Element Count    ${KORTTI}:has(h3:text-is("${ala}"))    ==    1
    Get Text    ${KORTTI}:has(h3:text-is("${ala}")) >> .task-meta    not contains    Parent:

Poistodialogi sulkeutuu Escapella
    [Documentation]    TC05-009. Odotettu tulos: Escape sulkee poistodialogin, eikä
    ...    tehtävää poisteta.
    [Tags]    selain
    ${otsikko}=    Set Variable    ${ETULIITE} poiston peruutus
    Luo Tehtava Rajapinnalla    ${otsikko}
    Reload
    Mene Testiprojektin Tehtaviin
    Click    ${KORTTI}:has(h3:text-is("${otsikko}")) >> button >> text="Delete"
    Wait For Elements State    role=dialog >> text="Delete task?"    visible    timeout=10s
    Keyboard Key    press    Escape
    Wait For Elements State    role=dialog    detached    timeout=5s
    Get Element Count    ${KORTTI}:has(h3:text-is("${otsikko}"))    ==    1

Tehtävän poisto varoittaa kirjatusta ajasta ja poistaa sen
    [Documentation]    TC05-010. Odotettu tulos: kun tehtävälle on kirjattu aikaa,
    ...    poistodialogi kertoo poistuvasta ajasta. Poiston jälkeen tehtävän
    ...    aikakirjaukset ovat poistuneet.
    [Tags]    selain
    ${otsikko}=    Set Variable    ${ETULIITE} aikatehtävä
    ${tehtava_id}=    Luo Tehtava Rajapinnalla    ${otsikko}
    Kirjaa Aikaa Rajapinnalla    ${PROJEKTI_ID}    ${tehtava_id}
    ${maara}=    Aikakirjausten Maara    taskId    ${tehtava_id}
    Should Be Equal As Integers    ${maara}    1
    Reload
    Mene Testiprojektin Tehtaviin
    Click    ${KORTTI}:has(h3:text-is("${otsikko}")) >> button >> text="Delete"
    Wait For Elements State    role=dialog >> text="Delete task?"    visible    timeout=10s
    Get Text    role=dialog    contains    tracked time
    Get Text    role=dialog    contains    5 min
    Click    role=dialog >> button >> text="Delete task"
    Wait For Elements State    ${KORTTI}:has(h3:text-is("${otsikko}"))    detached    timeout=10s
    ${maara}=    Aikakirjausten Maara    taskId    ${tehtava_id}
    Should Be Equal As Integers    ${maara}    0

Projektivalinta säilyy sivun päivityksen yli
    [Documentation]    TC05-011. Odotettu tulos: Tasks-sivulla valittu projekti on yhä
    ...    valittuna sivun päivityksen jälkeen ilman uutta valintaa.
    [Tags]    selain
    Reload
    Click    .sidebar-item >> text="Tasks"
    Wait For Elements State    h1 >> text="Tasks"    visible    timeout=10s
    Get Selected Options    id=tasks-project    value    ==    ${PROJEKTI_ID}

Tilan vaihto raahaamalla tallentuu
    [Documentation]    TC05-014. Odotettu tulos: kun tehtäväkortti raahataan To Do
    ...    -sarakkeesta Done-sarakkeeseen, kortti siirtyy sarakkeeseen ja on siellä sivun
    ...    päivityksen jälkeen. Rajapinnassa tehtävän sarake on Done ja sille on asetettu
    ...    valmistumispäivä, koska Done on Completed-statuksessa. Raahaus tehdään selaimen omilla raahaustapahtumilla, koska
    ...    tehtävätaulu käyttää HTML5-raahausta, jota pelkkä hiiren liike ei käynnistä.
    [Tags]    selain
    ${otsikko}=    Set Variable    ${ETULIITE} raahattava
    ${tehtava_id}=    Luo Tehtava Rajapinnalla    ${otsikko}
    Reload
    Mene Testiprojektin Tehtaviin
    ${kortti}=    Set Variable    ${KORTTI}:has(h3:text-is("${otsikko}"))
    Wait For Elements State    ${SARAKE.format("To Do")} >> ${kortti}    visible    timeout=10s
    Raahaa Tehtava Sarakkeeseen    ${otsikko}    Done
    Wait For Elements State    ${SARAKE.format("Done")} >> ${kortti}    visible    timeout=10s
    Reload
    Mene Testiprojektin Tehtaviin
    Get Element Count    ${SARAKE.format("Done")} >> ${kortti}    ==    1
    ${tehtava}=    Tehtava On Sarakkeessa    ${tehtava_id}    ${PROJEKTI_ID}    Done
    Should Not Be Equal    ${tehtava}[completedDate]    ${None}
    ...    msg=Done-sarakkeeseen siirretylle tehtävälle ei asetettu valmistumispäivää

Valmistumispäivä tallentuu Done-sarakkeeseen siirrettäessä
    [Documentation]    TC05-015. Odotettu tulos: kun muokkauslomakkeen Status-valikosta
    ...    valitaan Done, Completed date -kenttä tulee käyttöön, ja siihen voi antaa
    ...    valmistumispäivän. Tallennuksen jälkeen tehtävä on Done-sarakkeessa, ja
    ...    rajapinnassa sen sarake on Done ja valmistumispäivä on annettu päivä.
    [Tags]    selain
    ${otsikko}=    Set Variable    ${ETULIITE} valmistumispäivä
    ${tehtava_id}=    Luo Tehtava Rajapinnalla    ${otsikko}
    Reload
    Mene Testiprojektin Tehtaviin
    Click    ${KORTTI}:has(h3:text-is("${otsikko}")) >> button >> text="Edit"
    Wait For Elements State    role=dialog >> text="Edit task"    visible    timeout=5s
    Select Options By    ${KENTTA_TILA}    label    Done
    Wait For Elements State    ${KENTTA_VALMISTUMISPAIVA}    enabled    timeout=5s
    Fill Text    ${KENTTA_VALMISTUMISPAIVA}    2026-06-10
    Click    ${TALLENNA}
    ${kortti}=    Set Variable    ${KORTTI}:has(h3:text-is("${otsikko}"))
    Wait For Elements State    ${SARAKE.format("Done")} >> ${kortti}    visible    timeout=10s
    ${tehtava}=    Tehtava On Sarakkeessa    ${tehtava_id}    ${PROJEKTI_ID}    Done
    Should Start With    ${tehtava}[completedDate]    2026-06-10

Palautus aiempaan tilaan tyhjentää valmistumispäivän
    [Documentation]    TC05-016. Odotettu tulos: kun Done-sarakkeessa oleva tehtävä
    ...    raahataan takaisin To Do -sarakkeeseen, sen sarake on To Do ja
    ...    valmistumispäivä tyhjennetään,
    ...    jotta kalenteri ja aikajana eivät näytä tehtävää valmiina. Aloituspäivä
    ...    säilyy.
    [Tags]    selain
    ${otsikko}=    Set Variable    ${ETULIITE} palautettava
    ${tehtava_id}=    Luo Tehtava Rajapinnalla    ${otsikko}    sarake=Done
    ...    startDate=2026-06-01    completedDate=2026-06-10
    Reload
    Mene Testiprojektin Tehtaviin
    ${kortti}=    Set Variable    ${KORTTI}:has(h3:text-is("${otsikko}"))
    Wait For Elements State    ${SARAKE.format("Done")} >> ${kortti}    visible    timeout=10s
    Raahaa Tehtava Sarakkeeseen    ${otsikko}    To Do
    Wait For Elements State    ${SARAKE.format("To Do")} >> ${kortti}    visible    timeout=10s
    ${tehtava}=    Tehtava On Sarakkeessa    ${tehtava_id}    ${PROJEKTI_ID}    To Do
    Should Be Equal    ${tehtava}[completedDate]    ${None}
    ...    msg=Valmistumispäivä jäi voimaan, vaikka tehtävä palautettiin
    Should Start With    ${tehtava}[startDate]    2026-06-01

No project -valinta tallentuu Tasks-sivulla
    [Documentation]    TC05-017. Odotettu tulos: kun Tasks-sivun projektivalikosta
    ...    valitaan "No project", valinta tallentuu ilman virheilmoitusta ja säilyy sivun
    ...    päivityksen yli.
    [Tags]    selain
    Select Options By    id=tasks-project    value    no-project
    Wait For Load State    networkidle    timeout=10s
    Get Element Count    text="Invalid ID"    ==    0
    Reload
    Click    .sidebar-item >> text="Tasks"
    Wait For Elements State    h1 >> text="Tasks"    visible    timeout=10s
    Get Selected Options    id=tasks-project    value    ==    no-project
    Get Element Count    text="Invalid ID"    ==    0
    [Teardown]    Run Keyword And Ignore Error    Mene Testiprojektin Tehtaviin


*** Keywords ***
Valmistele Tehtavatestit
    [Documentation]    Kirjautuu testitunnuksella, luo ajolle satunnaisen etuliitteen ja
    ...    oman testiprojektin oletussarakkeilla, jonka tehtäviä testit käsittelevät.
    Avaa Selain
    Avaa Uusi Istunto
    Kirjaudu Sisaan
    ${tunniste}=    Generate Random String    6    [LOWER][NUMBERS]
    Set Suite Variable    ${ETULIITE}    Robot ${tunniste}
    ${projekti_id}=    Luo Projekti Oletussarakkeilla    ${ETULIITE} tehtäväprojekti
    Set Suite Variable    ${PROJEKTI_ID}    ${projekti_id}
    Set Suite Variable    ${KORTTI}    .task-item
    Set Suite Variable    ${SARAKE}    .task-column:has(.task-column-header h3:text-is("{}"))
    Set Suite Variable    ${KENTTA_OTSIKKO}    .task-form-grid label:has-text("Title") input
    Set Suite Variable    ${KENTTA_PRIORITEETTI}    .task-form-grid label:has-text("Priority") select
    Set Suite Variable    ${KENTTA_TILA}    id=task-form-status
    Set Suite Variable    ${KENTTA_PAATEHTAVA}    .task-form-grid label:has-text("Parent task") select
    Set Suite Variable    ${KENTTA_VALMISTUMISPAIVA}    .task-form-grid label:has-text("Completed date") input
    Set Suite Variable    ${KENTTA_KUVAUS}    .task-form-grid label:has-text("Description") textarea
    Set Suite Variable    ${TALLENNA}    .task-save-button
    Reload

Mene Testiprojektin Tehtaviin
    [Documentation]    Avaa Tasks-sivun ja valitsee testiprojektin projektivalikosta.
    Click    .sidebar-item >> text="Tasks"
    Wait For Elements State    h1 >> text="Tasks"    visible    timeout=10s
    Select Options By    id=tasks-project    value    ${PROJEKTI_ID}

Avaa Tehtavalomake
    [Documentation]    Avaa uuden tehtävän lomakkeen.
    Click    .tasks-create-button
    Wait For Elements State    ${KENTTA_OTSIKKO}    visible    timeout=5s

Raahaa Tehtava Sarakkeeseen
    [Documentation]    Raahaa tehtäväkortin annettuun sarakkeeseen lähettämällä samat
    ...    HTML5-raahaustapahtumat kuin selain oikeassa raahauksessa: dragstart kortille,
    ...    dragover ja drop sarakkeelle sekä dragend kortille. Tapahtumien välissä on
    ...    lyhyt tauko, jotta sovellus ehtii tallentaa raahattavan kortin ennen pudotusta.
    [Arguments]    ${otsikko}    ${sarake}
    ${tulos}=    Evaluate JavaScript    ${None}
    ...    async () => {
    ...        const tauko = () => new Promise(r => setTimeout(r, 200));
    ...        const kortti = [...document.querySelectorAll('.task-item')]
    ...            .find(k => k.querySelector('h3')?.textContent.trim() === '${otsikko}');
    ...        const kohde = [...document.querySelectorAll('.task-column')]
    ...            .find(s => s.querySelector('.task-column-header h3')?.textContent.trim() === '${sarake}');
    ...        if (!kortti || !kohde) return 'ei löytynyt';
    ...        const siirto = new DataTransfer();
    ...        kortti.dispatchEvent(new DragEvent('dragstart', { bubbles: true, cancelable: true, dataTransfer: siirto }));
    ...        await tauko();
    ...        kohde.dispatchEvent(new DragEvent('dragover', { bubbles: true, cancelable: true, dataTransfer: siirto }));
    ...        await tauko();
    ...        kohde.dispatchEvent(new DragEvent('drop', { bubbles: true, cancelable: true, dataTransfer: siirto }));
    ...        await tauko();
    ...        kortti.dispatchEvent(new DragEvent('dragend', { bubbles: true, cancelable: true, dataTransfer: siirto }));
    ...        return 'ok';
    ...    }
    Should Be Equal    ${tulos}    ok    msg=Raahattavaa korttia tai kohdesaraketta ei löytynyt

Siivoa Tehtavatestit
    [Documentation]    Poistaa testiprojektin kaikki tehtävät ja sen jälkeen projektin.
    ...    Alatehtävät irtoavat automaattisesti, kun päätehtävä poistetaan, ja tehtävän
    ...    poisto poistaa myös sen aikakirjaukset.
    ${tehtavat}=    Tee Kirjautunut Pyynto    GET    /tasks?projectId=${PROJEKTI_ID}
    FOR    ${tehtava}    IN    @{tehtavat.json()}
        Run Keyword And Ignore Error    Tee Kirjautunut Pyynto    DELETE    /tasks/${tehtava}[_id]
    END
    Run Keyword And Ignore Error    Tee Kirjautunut Pyynto    DELETE    /projects/${PROJEKTI_ID}
    Close Browser