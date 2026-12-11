*** Settings ***
Documentation     Product catalogue: product listing, the four sort options and the
...               catalogue defects of problem_user.
...
...               Sort tests read the displayed names/prices and compare them with a
...               correctly sorted copy, so they prove the order, not just the dropdown.

Resource          ../../resources/common.resource

Suite Setup       Start Browser Session
Suite Teardown    End Browser Session
Test Setup        Open Shop As    ${STANDARD_USER}
Test Teardown     Close Test Context

Test Tags         ui    inventory    regression


*** Test Cases ***
Catalogue Lists All Products
    [Documentation]    UI-INV-001. The catalogue shows all six products on offer.
    [Tags]    id:UI-INV-001    smoke
    Product Count Should Be    6

Products Can Be Sorted By Name From A To Z
    [Documentation]    UI-INV-002. A-Z is the default order, so the test sorts Z-A first to prove that
    ...    choosing A-Z really re-orders the list.
    [Tags]    id:UI-INV-002
    Sort Products By    Name (Z to A)
    Sort Products By    Name (A to Z)
    Product Names Should Be Sorted    ascending

Products Can Be Sorted By Name From Z To A
    [Documentation]    UI-INV-003. Choosing Z-A lists products in reverse alphabetical order.
    [Tags]    id:UI-INV-003    smoke
    Sort Products By    Name (Z to A)
    Product Names Should Be Sorted    descending

Products Can Be Sorted By Price From Low To High
    [Documentation]    UI-INV-004. Choosing low-to-high lists the cheapest product first.
    [Tags]    id:UI-INV-004
    Sort Products By    Price (low to high)
    Product Prices Should Be Sorted    ascending

Products Can Be Sorted By Price From High To Low
    [Documentation]    UI-INV-005. Choosing high-to-low lists the most expensive product first.
    [Tags]    id:UI-INV-005
    Sort Products By    Price (high to low)
    Product Prices Should Be Sorted    descending

Every Product Shows Its Own Image
    [Documentation]    UI-INV-006. Each product in the catalogue has a different product photo.
    [Tags]    id:UI-INV-006
    Every Product Should Have A Unique Image

Problem User Sees The Correct Product Images
    [Documentation]    UI-INV-901. KNOWN BUG (BUG-001): for problem_user every product shows the same placeholder image.
    [Tags]    id:UI-INV-901    known-bug    issue-1
    [Setup]    Open Shop As    ${PROBLEM_USER}
    Every Product Should Have A Unique Image

Problem User Can Sort Products By Name From Z To A
    [Documentation]    UI-INV-902. KNOWN BUG (BUG-002): for problem_user choosing a sort
    ...    option does not re-order the products.
    [Tags]    id:UI-INV-902    known-bug    issue-2
    [Setup]    Open Shop As    ${PROBLEM_USER}
    Sort Products By    Name (Z to A)
    Product Names Should Be Sorted    descending

Problem User Can Sort Products By Price From Low To High
    [Documentation]    UI-INV-903. KNOWN BUG (BUG-002): for problem_user choosing a sort
    ...    option does not re-order the products.
    [Tags]    id:UI-INV-903    known-bug    issue-2
    [Setup]    Open Shop As    ${PROBLEM_USER}
    Sort Products By    Price (low to high)
    Product Prices Should Be Sorted    ascending

Error User Can Sort Products By Name From Z To A
    [Documentation]    UI-INV-904. KNOWN BUG (BUG-010): for error_user choosing a sort option shows the alert
    ...    "Sorting is broken!" and does not re-order the products.
    [Tags]    id:UI-INV-904    known-bug    issue-10
    [Setup]    Open Shop As    ${ERROR_USER}
    Sort Products By    Name (Z to A)
    Product Names Should Be Sorted    descending
