*** Settings ***
Documentation    Testijoukko 5: Projektit.
...    Testaa projektien luonnin, muokkauksen, peruutuksen, repository-linkin ja
...    poistosäännöt selaimessa kuten oikea käyttäjä, sen, että projektin poisto
...    poistaa sen aikakirjaukset ja nollaa näkymävalinnat, sekä projektilistan
...    kokonaisajan. Lisäksi testataan projektilomakkeen sarakevalinnat (oletussarakkeet,
...    omat sarakkeet ja tyhjä taulu) ja sarakkeiden poisto projektin mukana.
...    Kattaa testitapaukset TC04-001 - TC04-009 ja TC04-012 - TC04-015.
...    Esivaatimus: .env-tiedoston testitili on luotu sovellukseen.
Resource    ../resources/yhteiset.robot
Suite Setup    Valmistele Projektitestit
Suite Teardown    Siivoa Projektitestit
Test Setup    Mene Projekteihin


*** Test Cases ***
Projektin luonti lomakkeella onnistuu
    [Documentation]    TC04-001. Odotettu tulos: lomakkeella luotu projekti näkyy
    ...    listassa annetulla nimellä, kuvauksella ja tilalla Active.
    [Tags]    selain
    ${nimi}=    Set Variable    ${ETULIITE} luonti
    Avaa Projektilomake
    Fill Text    ${KENTTA_NIMI}    ${nimi}
    Fill Text    ${KENTTA_KUVAUS}    Robotin luoma kuvaus
    Click    ${TALLENNA}
    Wait For Elements State    ${KORTTI}:has(h3:text-is("${nimi}"))    visible    timeout=10s
    Projektin Tila On    ${nimi}    active
    Get Text    ${KORTTI}:has(h3:text-is("${nimi}")) >> p    ==    Robotin luoma kuvaus

Projektia ei voi luoda ilman nimeä
    [Documentation]    TC04-002. Odotettu tulos: tyhjällä nimellä lomaketta ei lähetetä,
    ...    lomake pysyy auki eikä listaan tule uutta projektia.
    [Tags]    selain
    ${ennen}=    Get Element Count    ${KORTTI}
    Avaa Projektilomake
    Click    ${TALLENNA}
    Wait For Elements State    .project-form-panel    visible
    Get Element Count    ${KORTTI}    ==    ${ennen}
    Click    .project-form-actions >> text="Cancel"

Projektin muokkaus tallentuu
    [Documentation]    TC04-003. Odotettu tulos: muokattu nimi ja tila näkyvät listassa
    ...    ja säilyvät sivun päivityksen jälkeen.
    [Tags]    selain
    ${vanha}=    Set Variable    ${ETULIITE} muokattava
    ${uusi}=    Set Variable    ${ETULIITE} muokattu
    Luo Projekti Oletussarakkeilla    ${vanha}
    Reload
    Mene Projekteihin
    Click    ${KORTTI}:has(h3:text-is("${vanha}")) >> button >> text="Edit"
    Fill Text    ${KENTTA_NIMI}    ${uusi}
    Select Options By    ${KENTTA_TILA}    value    completed
    Click    ${TALLENNA}
    Wait For Elements State    ${KORTTI}:has(h3:text-is("${uusi}"))    visible    timeout=10s
    Reload
    Mene Projekteihin
    Projektin Tila On    ${uusi}    completed
    Get Element Count    ${KORTTI}:has(h3:text-is("${vanha}"))    ==    0

Muokkauksen peruutus ei muuta projektia
    [Documentation]    TC04-004. Odotettu tulos: kun muokkaus perutaan, projektin nimi
    ...    pysyy ennallaan.
    [Tags]    selain
    ${nimi}=    Set Variable    ${ETULIITE} peruutus
    Luo Projekti Oletussarakkeilla    ${nimi}
    Reload
    Mene Projekteihin
    Click    ${KORTTI}:has(h3:text-is("${nimi}")) >> button >> text="Edit"
    Fill Text    ${KENTTA_NIMI}    ${nimi} ei saa tallentua
    Click    .project-form-actions >> text="Cancel"
    Wait For Elements State    .project-form-panel    detached    timeout=5s
    Get Element Count    ${KORTTI}:has(h3:text-is("${nimi}"))    ==    1

Repository-linkki avautuu turvallisesti
    [Documentation]    TC04-005. Odotettu tulos: repository-linkki avautuu uuteen
    ...    välilehteen, eikä avattu sivu saa viittausta sovellukseen (rel=noreferrer).
    [Tags]    selain    tietoturva
    ${nimi}=    Set Variable    ${ETULIITE} repository
    Luo Projekti Oletussarakkeilla    ${nimi}    repositoryUrl=https://github.com/example/repo
    Reload
    Mene Projekteihin
    ${linkki}=    Set Variable    ${KORTTI}:has(h3:text-is("${nimi}")) >> a.project-repository
    Get Attribute    ${linkki}    href    ==    https://github.com/example/repo
    Get Attribute    ${linkki}    target    ==    _blank
    Get Attribute    ${linkki}    rel    contains    noreferrer

Tyhjän projektin poisto onnistuu
    [Documentation]    TC04-006. Odotettu tulos: poistovahvistus avautuu, ja vahvistuksen
    ...    jälkeen projekti katoaa listasta myös sivun päivityksen jälkeen.
    [Tags]    selain
    ${nimi}=    Set Variable    ${ETULIITE} poistettava
    Luo Projekti Oletussarakkeilla    ${nimi}
    Reload
    Mene Projekteihin
    Click    ${KORTTI}:has(h3:text-is("${nimi}")) >> button >> text="Delete"
    Wait For Elements State    role=dialog >> text="Delete project?"    visible    timeout=10s
    Click    role=dialog >> button >> text="Delete project"
    Wait For Elements State    ${KORTTI}:has(h3:text-is("${nimi}"))    detached    timeout=10s
    Reload
    Mene Projekteihin
    Get Element Count    ${KORTTI}:has(h3:text-is("${nimi}"))    ==    0

Ei-tyhjän projektin poisto estetään
    [Documentation]    TC04-007. Odotettu tulos: kun projektissa on tehtävä, poistodialogi
    ...    kertoo syyn eikä näytä poistopainiketta. Projekti säilyy.
    [Tags]    selain
    ${nimi}=    Set Variable    ${ETULIITE} ei tyhjä
    ${projekti_id}=    Luo Projekti Oletussarakkeilla    ${nimi}
    Luo Tehtava Rajapinnalla    Robotin tehtävä    projectId=${projekti_id}
    Reload
    Mene Projekteihin
    Click    ${KORTTI}:has(h3:text-is("${nimi}")) >> button >> text="Delete"
    Wait For Elements State    role=dialog >> text=/Delete them first/    visible    timeout=10s
    Get Element Count    role=dialog >> button >> text="Delete project"    ==    0
    Keyboard Key    press    Escape
    Get Element Count    ${KORTTI}:has(h3:text-is("${nimi}"))    ==    1

Poistodialogi sulkeutuu Escapella
    [Documentation]    TC04-008. Odotettu tulos: Escape sulkee poistodialogin, eikä
    ...    projektia poisteta.
    [Tags]    selain
    ${nimi}=    Set Variable    ${ETULIITE} escape
    Luo Projekti Oletussarakkeilla    ${nimi}
    Reload
    Mene Projekteihin
    Click    ${KORTTI}:has(h3:text-is("${nimi}")) >> button >> text="Delete"
    Wait For Elements State    role=dialog    visible    timeout=10s
    Keyboard Key    press    Escape
    Wait For Elements State    role=dialog    detached    timeout=5s
    Get Element Count    ${KORTTI}:has(h3:text-is("${nimi}"))    ==    1

Projektin poisto poistaa aikakirjaukset ja nollaa näkymävalinnan
    [Documentation]    TC04-009. Odotettu tulos: kun projektille on kirjattu aikaa ilman
    ...    tehtävää ja projekti on valittuna Tasks-näkymässä, poistodialogi kertoo
    ...    poistuvasta ajasta. Poiston jälkeen projektin aikakirjaukset ovat poistuneet
    ...    ja Tasks-näkymän valinta on nollattu.
    [Tags]    selain
    ${nimi}=    Set Variable    ${ETULIITE} aikaprojekti
    ${projekti_id}=    Luo Projekti Oletussarakkeilla    ${nimi}
    Kirjaa Aikaa Rajapinnalla    ${projekti_id}
    ${maara}=    Aikakirjausten Maara    projectId    ${projekti_id}
    Should Be Equal As Integers    ${maara}    1
    ${runko}=    Create Dictionary    selectedProjectId=${projekti_id}
    ${valinta}=    Tee Kirjautunut Pyynto    PUT    /tasks-view    ${runko}
    Should Be Equal As Integers    ${valinta.status_code}    200
    Reload
    Mene Projekteihin
    Click    ${KORTTI}:has(h3:text-is("${nimi}")) >> button >> text="Delete"
    Wait For Elements State    role=dialog >> text="Delete project?"    visible    timeout=10s
    Get Text    role=dialog    contains    tracked time
    Click    role=dialog >> button >> text="Delete project"
    Wait For Elements State    ${KORTTI}:has(h3:text-is("${nimi}"))    detached    timeout=10s
    ${maara}=    Aikakirjausten Maara    projectId    ${projekti_id}
    Should Be Equal As Integers    ${maara}    0
    ${nakyma}=    Tee Kirjautunut Pyynto    GET    /tasks-view
    Should Be Equal As Integers    ${nakyma.status_code}    200
    ${nollattu}=    Evaluate    ($nakyma.json() or {}).get('selectedProjectId') in (None, '')
    Should Be True    ${nollattu}    msg=Tasks-näkymän valinta ei nollautunut: ${nakyma.text}

Projektilistan kokonaisaika näkyy oikein
    [Documentation]    TC04-012. Odotettu tulos: projektikortin Total time näyttää
    ...    kokonaisajan. Kun projektin tehtävän arvio on 30 min ja sille on kirjattu
    ...    5 min, kokonaisaika on 35 min. Tyhjän projektin kokonaisaika on 0 h.
    [Tags]    selain
    ${nimi}=    Set Variable    ${ETULIITE} kokonaisaika
    ${tyhja}=    Set Variable    ${ETULIITE} tyhjä kokonaisaika
    ${projekti_id}=    Luo Projekti Oletussarakkeilla    ${nimi}
    Luo Projekti Oletussarakkeilla    ${tyhja}
    ${tehtava_id}=    Luo Tehtava Rajapinnalla    ${ETULIITE} arvioitu tehtävä
    ...    projectId=${projekti_id}    estimatedMinutes=${30}
    Kirjaa Aikaa Rajapinnalla    ${projekti_id}    ${tehtava_id}
    Reload
    Mene Projekteihin
    Get Text    ${KORTTI}:has(h3:text-is("${nimi}")) >> .project-tracked-time    ==    35 min
    Get Text    ${KORTTI}:has(h3:text-is("${tyhja}")) >> .project-tracked-time    ==    0 h

Projektilomakkeen oletussarakkeet luodaan projektille
    [Documentation]    TC04-013. Odotettu tulos: uuden projektin lomakkeessa sarakevalinnan
    ...    oletus on "Default columns (To Do, Doing, Done)". Lomakkeella luodun projektin
    ...    taululla ovat sarakkeet To Do, Doing ja Done tässä järjestyksessä statuksilla
    ...    todo, in-progress ja completed, ja ne näkyvät Tasks-sivulla.
    [Tags]    selain
    ${nimi}=    Set Variable    ${ETULIITE} lomakkeen oletussarakkeet
    Avaa Projektilomake
    Get Checkbox State    ${SARAKEVALINTA.format("Default columns (To Do, Doing, Done)")}    ==    checked
    Fill Text    ${KENTTA_NIMI}    ${nimi}
    Click    ${TALLENNA}
    Wait For Elements State    ${KORTTI}:has(h3:text-is("${nimi}"))    visible    timeout=10s
    ${projekti_id}=    Hae Projektin Tunniste    ${nimi}
    ${sarakkeet}=    Hae Taulun Sarakkeet    ${projekti_id}
    ${nimet}=    Evaluate    [s['name'] for s in $sarakkeet]
    ${statukset}=    Evaluate    [s['category'] for s in $sarakkeet]
    Should Be Equal    ${nimet}    ${{['To Do', 'Doing', 'Done']}}
    Should Be Equal    ${statukset}    ${{['todo', 'in-progress', 'completed']}}
    Click    .sidebar-item >> text="Tasks"
    Wait For Elements State    h1 >> text="Tasks"    visible    timeout=10s
    Select Options By    id=tasks-project    value    ${projekti_id}
    Wait For Elements State    .task-column >> nth=0    visible    timeout=10s
    ${otsikot}=    Evaluate JavaScript    ${None}
    ...    () => [...document.querySelectorAll('.task-column .task-column-header h3')].map(h => h.textContent.trim())
    Should Be Equal    ${otsikot}    ${{['To Do', 'Doing', 'Done']}}

Projektilomakkeen omat sarakkeet ja tyhjä taulu
    [Documentation]    TC04-014. Odotettu tulos: kun lomakkeessa valitaan "Custom columns" ja
    ...    lisätään Not started -statukseen sarake Backlog ja Completed-statukseen sarake
    ...    Valmis, projektin taululla ovat vain nämä sarakkeet oikeilla statuksilla. Kun
    ...    valitaan "No columns yet", projektille ei luoda sarakkeita.
    [Tags]    selain
    ${omat}=    Set Variable    ${ETULIITE} omat sarakkeet
    ${tyhja}=    Set Variable    ${ETULIITE} ei sarakkeita
    Avaa Projektilomake
    Fill Text    ${KENTTA_NIMI}    ${omat}
    Check Checkbox    ${SARAKEVALINTA.format("Custom columns")}
    Click    .board-column-group[data-group="todo"] >> .board-column-setup-add
    Fill Text    input[aria-label="Not started column name"]    Backlog
    Click    .board-column-group[data-group="completed"] >> .board-column-setup-add
    Fill Text    input[aria-label="Completed column name"]    Valmis
    Click    ${TALLENNA}
    Wait For Elements State    ${KORTTI}:has(h3:text-is("${omat}"))    visible    timeout=10s
    ${projekti_id}=    Hae Projektin Tunniste    ${omat}
    ${sarakkeet}=    Hae Taulun Sarakkeet    ${projekti_id}
    ${nimet}=    Evaluate    [s['name'] for s in $sarakkeet]
    ${statukset}=    Evaluate    [s['category'] for s in $sarakkeet]
    Should Be Equal    ${nimet}    ${{['Backlog', 'Valmis']}}
    Should Be Equal    ${statukset}    ${{['todo', 'completed']}}
    Avaa Projektilomake
    Fill Text    ${KENTTA_NIMI}    ${tyhja}
    Check Checkbox    ${SARAKEVALINTA.format("No columns yet")}
    Click    ${TALLENNA}
    Wait For Elements State    ${KORTTI}:has(h3:text-is("${tyhja}"))    visible    timeout=10s
    ${projekti_id}=    Hae Projektin Tunniste    ${tyhja}
    ${sarakkeet}=    Hae Taulun Sarakkeet    ${projekti_id}
    Should Be Empty    ${sarakkeet}    msg=Projektille luotiin sarakkeita, vaikka valittiin No columns yet

Projektin poisto poistaa sen sarakkeet
    [Documentation]    TC04-015. Odotettu tulos: kun tyhjä projekti poistetaan, myös sen
    ...    tehtävätaulun sarakkeet poistuvat, eikä niitä ole enää sarakelistassa.
    [Tags]    api
    ${projekti_id}=    Luo Projekti Oletussarakkeilla    ${ETULIITE} sarakkeiden poisto
    ${sarakkeet}=    Hae Taulun Sarakkeet    ${projekti_id}
    Length Should Be    ${sarakkeet}    3
    ${vastaus}=    Tee Kirjautunut Pyynto    DELETE    /projects/${projekti_id}
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ${lista}=    Tee Kirjautunut Pyynto    GET    /board-columns
    Should Not Contain    ${lista.text}    ${projekti_id}    msg=Poistetun projektin sarakkeita jäi jäljelle
    FOR    ${sarake}    IN    @{sarakkeet}
        Should Not Contain    ${lista.text}    ${sarake}[_id]
    END


*** Keywords ***
Valmistele Projektitestit
    [Documentation]    Kirjautuu testitunnuksella ja luo ajolle satunnaisen etuliitteen,
    ...    jotta testien projektit erottuvat aiemmista ajoista ja siivous osuu vain niihin.
    Avaa Selain
    Avaa Uusi Istunto
    Kirjaudu Sisaan
    ${tunniste}=    Generate Random String    6    [LOWER][NUMBERS]
    Set Suite Variable    ${ETULIITE}    Robot ${tunniste}
    Set Suite Variable    ${KORTTI}    .project-item
    Set Suite Variable    ${KENTTA_NIMI}    .project-form-grid label:has-text("Name") input
    Set Suite Variable    ${KENTTA_TILA}    .project-form-grid label:has-text("Status") select
    Set Suite Variable    ${KENTTA_KUVAUS}    .project-form-grid label:has-text("Description") textarea
    Set Suite Variable    ${TALLENNA}    .project-save-button
    Set Suite Variable    ${SARAKEVALINTA}    .board-column-setup-option:has-text("{}") >> input[type="radio"]

Mene Projekteihin
    [Documentation]    Avaa Projects-sivun sivupalkista ja odottaa sen latautuvan.
    Click    .sidebar-item >> text="Projects"
    Wait For Elements State    h1 >> text="Projects"    visible    timeout=10s

Avaa Projektilomake
    [Documentation]    Avaa uuden projektin lomakkeen.
    Click    .projects-create-button
    Wait For Elements State    .project-form-panel    visible    timeout=5s

Projektin Tila On
    [Documentation]    Tarkistaa projektin tilan tilamerkin CSS-luokasta. Näkyvää tekstiä
    ...    ei verrata, koska CSS näyttää sen isoilla kirjaimilla.
    [Arguments]    ${nimi}    ${tila}
    Get Element Count
    ...    ${KORTTI}:has(h3:text-is("${nimi}")) >> .project-status.${tila}    ==    1

Hae Projektin Tunniste
    [Documentation]    Hakee käyttöliittymässä luodun projektin tunnisteen nimen perusteella.
    [Arguments]    ${nimi}
    ${vastaus}=    Tee Kirjautunut Pyynto    GET    /projects
    Should Be Equal As Integers    ${vastaus.status_code}    200
    ${tunnisteet}=    Evaluate    [p['_id'] for p in $vastaus.json() if p['name'] == $nimi]
    Should Not Be Empty    ${tunnisteet}    msg=Projektia ${nimi} ei löytynyt
    RETURN    ${tunnisteet}[0]

Siivoa Projektitestit
    [Documentation]    Poistaa tämän ajon projektit (nimi alkaa ajon etuliitteellä) ja niiden
    ...    tehtävät. Tehtävät poistetaan ensin, koska ei-tyhjää projektia ei voi poistaa.
    ...    Tehtävän poisto poistaa myös sen aikakirjaukset.
    Run Keyword And Ignore Error    Tee Kirjautunut Pyynto    DELETE    /active-timer
    ${vastaus}=    Tee Kirjautunut Pyynto    GET    /projects
    FOR    ${projekti}    IN    @{vastaus.json()}
        IF    $projekti['name'].startswith($ETULIITE)
            Poista Projekti Tehtavineen    ${projekti}[_id]
        END
    END
    Close Browser