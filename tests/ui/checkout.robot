*** Settings ***
Documentation     Checkout: the end-to-end purchase, price calculation on the order
...               overview and validation of the customer form.

Resource          ../../resources/common.resource

Suite Setup       Start Browser Session
Suite Teardown    End Browser Session
Test Setup        Open Shop As    ${STANDARD_USER}
Test Teardown     Close Test Context

Test Tags         ui    checkout    regression


*** Variables ***
${BACKPACK}         Sauce Labs Backpack
${FLEECE_JACKET}    Sauce Labs Fleece Jacket
${BOLT_SHIRT}       Sauce Labs Bolt T-Shirt


*** Test Cases ***
Customer Can Complete A Purchase
    [Documentation]    UI-CHK-001. A customer buys two products from cart to confirmation, and the cart
    ...    is empty afterwards.
    [Tags]    id:UI-CHK-001    smoke
    Add Products To Cart    ${BACKPACK}    ${BOLT_SHIRT}
    Open Cart
    Go To Order Overview As New Customer
    Order Overview Should List Exactly    ${BACKPACK}    ${BOLT_SHIRT}
    Finish Order
    Order Confirmation Should Be Displayed
    Cart Badge Should Not Be Shown

Order Total Is Item Total Plus Tax
    [Documentation]    UI-CHK-002. The overview adds up the catalogue prices, charges 8% tax rounded to
    ...    the cent, and the total is item total + tax.
    [Tags]    id:UI-CHK-002    smoke
    Add Products To Cart    ${BACKPACK}    ${FLEECE_JACKET}    ${BOLT_SHIRT}
    ${catalogue_total}=    Get Combined Price Of Products    ${BACKPACK}    ${FLEECE_JACKET}    ${BOLT_SHIRT}
    Open Cart
    Go To Order Overview As New Customer
    Item Total Should Be    ${catalogue_total}
    Tax Should Be Charged At Standard Rate
    Order Total Should Equal Item Total Plus Tax

Checkout Requires All Customer Details
    [Documentation]    UI-CHK-003. Each required field of the customer form is validated with its own message.
    [Tags]    id:UI-CHK-003    negative
    [Setup]    Open Checkout With One Product
    [Template]    Checkout Should Reject Missing Details
    ${EMPTY}    Smith    SW1A 1AA    Error: First Name is required
    Jane    ${EMPTY}    SW1A 1AA    Error: Last Name is required
    Jane    Smith    ${EMPTY}    Error: Postal Code is required

Problem User Can Enter Their Last Name At Checkout
    [Documentation]    UI-CHK-901. KNOWN BUG (BUG-004): for problem_user typing in the Last Name field changes the
    ...    First Name field instead, so checkout cannot continue.
    [Tags]    id:UI-CHK-901    known-bug    issue-4
    [Setup]    Open Checkout With One Product    ${PROBLEM_USER}
    ${customer}=    Generate Checkout Customer
    Enter Customer    ${customer}
    Customer Form Should Contain    ${customer}


*** Keywords ***
Open Checkout With One Product
    [Documentation]    Test setup: logs in as ``user``, adds one product and opens checkout step one.
    [Arguments]    ${user}=${STANDARD_USER}
    Open Shop As    ${user}
    Add Product To Cart    ${BACKPACK}
    Open Cart
    Proceed To Checkout
    Customer Information Page Should Be Displayed
