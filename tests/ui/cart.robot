*** Settings ***
Documentation     Shopping cart: adding and removing products, the cart badge count
...               and the cart contents.

Resource          ../../resources/common.resource

Suite Setup       Start Browser Session
Suite Teardown    End Browser Session
Test Setup        Open Shop As    ${STANDARD_USER}
Test Teardown     Close Test Context

Test Tags         ui    cart    regression


*** Variables ***
${BACKPACK}      Sauce Labs Backpack
${BIKE_LIGHT}    Sauce Labs Bike Light
${ONESIE}        Sauce Labs Onesie


*** Test Cases ***
Adding A Product Shows It On The Cart Badge
    [Documentation]    UI-CART-001. After adding one product the cart icon shows 1.
    [Tags]    id:UI-CART-001    smoke
    Cart Badge Should Not Be Shown
    Add Product To Cart    ${BACKPACK}
    Cart Badge Should Show    1

Cart Badge Counts Every Added Product
    [Documentation]    UI-CART-002. The cart icon counts each product added.
    [Tags]    id:UI-CART-002
    Add Products To Cart    ${BACKPACK}    ${BIKE_LIGHT}    ${ONESIE}
    Cart Badge Should Show    3

Removing A Product Lowers The Cart Badge
    [Documentation]    UI-CART-003. Removing a product from the catalogue page lowers the count by one.
    [Tags]    id:UI-CART-003
    Add Products To Cart    ${BACKPACK}    ${BIKE_LIGHT}
    Remove Product From Catalogue Page    ${BACKPACK}
    Cart Badge Should Show    1

Removing The Last Product Hides The Cart Badge
    [Documentation]    UI-CART-004. An empty cart shows no number on the cart icon.
    [Tags]    id:UI-CART-004
    Add Product To Cart    ${BACKPACK}
    Remove Product From Catalogue Page    ${BACKPACK}
    Cart Badge Should Not Be Shown

Cart Lists Exactly The Products That Were Added
    [Documentation]    UI-CART-005. The cart page holds the added products and nothing else.
    [Tags]    id:UI-CART-005    smoke
    Add Products To Cart    ${BACKPACK}    ${ONESIE}
    Open Cart
    Cart Should Contain Exactly    ${BACKPACK}    ${ONESIE}

Product Can Be Removed On The Cart Page
    [Documentation]    UI-CART-006. Removing a product on the cart page updates both the list and the badge.
    [Tags]    id:UI-CART-006
    Add Products To Cart    ${BACKPACK}    ${BIKE_LIGHT}
    Open Cart
    Remove Product From Cart Page    ${BIKE_LIGHT}
    Cart Should Contain Exactly    ${BACKPACK}
    Cart Badge Should Show    1

Problem User Can Add Every Product To The Cart
    [Documentation]    UI-CART-901. KNOWN BUG (BUG-003): for problem_user some "Add to cart" buttons do nothing,
    ...    so the cart ends up with fewer products than were added.
    [Tags]    id:UI-CART-901    known-bug    issue-3
    [Setup]    Open Shop As    ${PROBLEM_USER}
    Add Every Product To Cart
    Cart Badge Should Show    6

Error User Can Add Every Product To The Cart
    [Documentation]    UI-CART-902. KNOWN BUG (BUG-011): for error_user "Add to cart" does nothing for three of
    ...    the six products, so the badge shows 3.
    [Tags]    id:UI-CART-902    known-bug    issue-11
    [Setup]    Open Shop As    ${ERROR_USER}
    Add Every Product To Cart
    Cart Badge Should Show    6

Error User Can Remove A Product On The Catalogue Page
    [Documentation]    UI-CART-903. KNOWN BUG (BUG-012): for error_user "Remove" on the catalogue page does
    ...    nothing, so the product stays in the cart. Removing it on the cart page works.
    [Tags]    id:UI-CART-903    known-bug    issue-12
    [Setup]    Open Shop As    ${ERROR_USER}
    Add Product To Cart    ${BACKPACK}
    Cart Badge Should Show    1
    Set Browser Timeout    ${NO_RESPONSE_TIMEOUT}    scope=Test
    Remove Product From Catalogue Page    ${BACKPACK}
    Cart Badge Should Not Be Shown
