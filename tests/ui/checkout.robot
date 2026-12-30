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

Cancelling Customer Information Returns To The Cart
    [Documentation]    UI-CHK-004. "Cancel" on the customer information step goes back to the cart,
    ...    which still holds the product.
    [Tags]    id:UI-CHK-004
    [Setup]    Open Checkout With One Product
    Cancel Checkout
    Cart Page Should Be Displayed
    Cart Should Contain Exactly    ${BACKPACK}
    Cart Badge Should Show    1

Cancelling The Order Overview Returns To The Catalogue
    [Documentation]    UI-CHK-005. "Cancel" on the order overview goes back to the catalogue without
    ...    placing the order, so the product stays in the cart.
    [Tags]    id:UI-CHK-005
    Add Product To Cart    ${BACKPACK}
    Open Cart
    Go To Order Overview As New Customer
    Cancel Checkout
    Products Page Should Be Displayed
    Cart Badge Should Show    1
    Open Cart
    Cart Should Contain Exactly    ${BACKPACK}

Back Home After An Order Shows An Empty Cart
    [Documentation]    UI-CHK-006. "Back Home" on the order confirmation returns to the catalogue,
    ...    and the cart is empty.
    [Tags]    id:UI-CHK-006
    Add Product To Cart    ${BACKPACK}
    Open Cart
    Go To Order Overview As New Customer
    Finish Order
    Order Confirmation Should Be Displayed
    Go Back Home
    Products Page Should Be Displayed
    Cart Badge Should Not Be Shown

Problem User Can Enter Their Last Name At Checkout
    [Documentation]    UI-CHK-901. KNOWN BUG (BUG-004): for problem_user typing in the Last Name field changes the
    ...    First Name field instead, so checkout cannot continue.
    [Tags]    id:UI-CHK-901    known-bug    issue-4
    [Setup]    Open Checkout With One Product    ${PROBLEM_USER}
    ${customer}=    Generate Checkout Customer
    Enter Customer    ${customer}
    Customer Form Should Contain    ${customer}

Error User Can Enter Their Last Name At Checkout
    [Documentation]    UI-CHK-902. KNOWN BUG (BUG-013): for error_user typing in the Last Name field has
    ...    no effect; the field stays empty.
    [Tags]    id:UI-CHK-902    known-bug    issue-13
    [Setup]    Open Checkout With One Product    ${ERROR_USER}
    ${customer}=    Generate Checkout Customer
    Enter Customer    ${customer}
    Customer Form Should Contain    ${customer}

Error User Cannot Continue Without A Last Name
    [Documentation]    UI-CHK-903. KNOWN BUG (BUG-014): for error_user the customer form accepts an empty
    ...    Last Name and goes on to the order overview instead of showing the required-field error.
    [Tags]    id:UI-CHK-903    known-bug    issue-14
    [Setup]    Open Checkout With One Product    ${ERROR_USER}
    Set Browser Timeout    ${NO_RESPONSE_TIMEOUT}    scope=Test
    Checkout Should Reject Missing Details    Jane    ${EMPTY}    SW1A 1AA    Error: Last Name is required

Error User Can Finish An Order
    [Documentation]    UI-CHK-904. KNOWN BUG (BUG-015): for error_user "Finish" on the order overview does
    ...    nothing, so the order can never be placed.
    [Tags]    id:UI-CHK-904    known-bug    issue-15
    [Setup]    Open Shop As    ${ERROR_USER}
    Add Product To Cart    ${BACKPACK}
    Open Cart
    Go To Order Overview As New Customer
    Set Browser Timeout    ${NO_RESPONSE_TIMEOUT}    scope=Test
    Finish Order
    Order Confirmation Should Be Displayed


*** Keywords ***
Open Checkout With One Product
    [Documentation]    Test setup: logs in as ``user``, adds one product and opens checkout step one.
    [Arguments]    ${user}=${STANDARD_USER}
    Open Shop As    ${user}
    Add Product To Cart    ${BACKPACK}
    Open Cart
    Proceed To Checkout
    Customer Information Page Should Be Displayed
