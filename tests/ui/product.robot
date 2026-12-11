*** Settings ***
Documentation     Product detail page: opening a product from the catalogue, adding it to the
...               cart from there and going back, plus the detail-page defect of problem_user.

Resource          ../../resources/common.resource

Suite Setup       Start Browser Session
Suite Teardown    End Browser Session
Test Setup        Open Shop As    ${STANDARD_USER}
Test Teardown     Close Test Context

Test Tags         ui    product    regression


*** Variables ***
${BACKPACK}    Sauce Labs Backpack


*** Test Cases ***
Product Details Match The Catalogue
    [Documentation]    UI-PROD-001. A product's detail page shows the same name and price as its
    ...    catalogue card, plus a description.
    [Tags]    id:UI-PROD-001
    ${price}=    Get Price Of Product    ${BACKPACK}
    Open Product Details    ${BACKPACK}
    Product Details Should Show    ${BACKPACK}    ${price}

Every Product Opens Its Own Detail Page
    [Documentation]    UI-PROD-002. Clicking each product in the catalogue opens the detail page of
    ...    that product, with the same name, price and image as its catalogue card.
    [Tags]    id:UI-PROD-002
    Catalogue Should Match Product Details    name    price    image

Product Can Be Added To The Cart From Its Detail Page
    [Documentation]    UI-PROD-003. "Add to cart" on the detail page adds the product, and "Back to
    ...    products" returns to the catalogue with the cart kept.
    [Tags]    id:UI-PROD-003
    Open Product Details    ${BACKPACK}
    Add Product To Cart From Details
    Cart Badge Should Show    1
    Go Back To Products
    Products Page Should Be Displayed
    Cart Badge Should Show    1
    Open Cart
    Cart Should Contain Exactly    ${BACKPACK}

Problem User Opens The Product That Was Clicked
    [Documentation]    UI-PROD-901. KNOWN BUG (BUG-009): for problem_user clicking a product opens the
    ...    detail page of a different product, or "ITEM NOT FOUND".
    [Tags]    id:UI-PROD-901    known-bug    issue-9
    [Setup]    Open Shop As    ${PROBLEM_USER}
    Catalogue Should Match Product Details    name

Visual User Sees The Real Prices In The Catalogue
    [Documentation]    UI-PROD-902. KNOWN BUG (BUG-016): for visual_user the catalogue shows wrong prices that
    ...    change on every login, while the detail page and the cart show the real price.
    [Tags]    id:UI-PROD-902    known-bug    issue-16
    [Setup]    Open Shop As    ${VISUAL_USER}
    Catalogue Should Match Product Details    price

Visual User Sees The Real Product Images In The Catalogue
    [Documentation]    UI-PROD-903. KNOWN BUG (BUG-017): for visual_user the catalogue shows the placeholder
    ...    image for Sauce Labs Backpack, while its detail page shows the real photo.
    [Tags]    id:UI-PROD-903    known-bug    issue-17
    [Setup]    Open Shop As    ${VISUAL_USER}
    Catalogue Should Match Product Details    image
