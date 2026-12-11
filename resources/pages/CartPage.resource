*** Settings ***
Documentation    Page object for the shopping cart page and the cart icon in the header.

Library          Collections
Library          Browser


*** Variables ***
${CART_LINK}             [data-test="shopping-cart-link"]
${CART_BADGE}            [data-test="shopping-cart-badge"]
${CART_TITLE}            [data-test="title"]
${CART_ITEM}             [data-test="inventory-item"]
${CART_ITEM_NAME}        [data-test="inventory-item-name"]
${CART_REMOVE_BUTTON}    [data-test^="remove"]
${CHECKOUT_BUTTON}       [data-test="checkout"]


*** Keywords ***
Open Cart
    [Documentation]    Opens the cart via the cart icon in the header.
    Click    ${CART_LINK}
    Cart Page Should Be Displayed

Cart Page Should Be Displayed
    [Documentation]    Verifies the cart page is shown.
    Get Text    ${CART_TITLE}    ==    Your Cart

Cart Badge Should Show
    [Documentation]    Verifies the number on the cart icon.
    [Arguments]    ${expected_count}
    Get Text    ${CART_BADGE}    ==    ${expected_count}

Cart Badge Should Not Be Shown
    [Documentation]    Verifies the cart icon shows no number (empty cart).
    Wait For Elements State    ${CART_BADGE}    detached

Cart Should Contain Exactly
    [Documentation]    Verifies the cart holds exactly the named products, in any order.
    [Arguments]    @{expected_products}
    ${actual}=    Evaluate JavaScript    ${CART_ITEM_NAME}
    ...    (elements) => elements.map(e => e.textContent.trim())    all_elements=${TRUE}
    Sort List    ${actual}
    Sort List    ${expected_products}
    Lists Should Be Equal    ${actual}    ${expected_products}

Remove Product From Cart Page
    [Documentation]    Clicks "Remove" on the named product while on the cart page.
    [Arguments]    ${product_name}
    Click    ${CART_ITEM}:has(${CART_ITEM_NAME}:text-is("${product_name}")) >> ${CART_REMOVE_BUTTON}

Proceed To Checkout
    [Documentation]    Clicks "Checkout" on the cart page.
    Click    ${CHECKOUT_BUTTON}
