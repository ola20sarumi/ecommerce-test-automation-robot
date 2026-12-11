*** Settings ***
Documentation    Page object for the product detail page, opened by clicking a product name
...              in the catalogue.

Library          Collections
Library          Browser


*** Variables ***
${DETAIL_NAME}             [data-test="inventory-item-name"]
${DETAIL_PRICE}            [data-test="inventory-item-price"]
${DETAIL_DESCRIPTION}      [data-test="inventory-item-desc"]
${DETAIL_ADD_BUTTON}       [data-test="add-to-cart"]
${DETAIL_REMOVE_BUTTON}    [data-test="remove"]
${BACK_TO_PRODUCTS}        [data-test="back-to-products"]
${DETAIL_IMAGE}            [data-test="inventory-item"] img


*** Keywords ***
Product Details Should Show
    [Documentation]    Verifies the detail page shows the named product at the given price,
    ...    with a description.
    [Arguments]    ${product_name}    ${price}
    Get Text    ${DETAIL_NAME}    ==    ${product_name}
    ${shown}=    Get Text    ${DETAIL_PRICE}
    Should Be Equal As Numbers    ${shown.replace('$', '')}    ${price}
    ...    msg=Detail page price ${shown} does not match the catalogue price ${price}.
    Get Text    ${DETAIL_DESCRIPTION}    !=    ${EMPTY}

Get Opened Product Details
    [Documentation]    Returns the name, price (as shown, e.g. ``$29.99``) and image source of the
    ...    product on the detail page.
    ${name}=    Get Text    ${DETAIL_NAME}
    ${price}=    Get Text    ${DETAIL_PRICE}
    ${image}=    Get Attribute    ${DETAIL_IMAGE}    src
    VAR    &{details}=    name=${name}    price=${price}    image=${image}
    RETURN    ${details}

Add Product To Cart From Details
    [Documentation]    Clicks "Add to cart" on the detail page and verifies the button turns into "Remove".
    Click    ${DETAIL_ADD_BUTTON}
    Get Text    ${DETAIL_REMOVE_BUTTON}    ==    Remove

Go Back To Products
    [Documentation]    Clicks "Back to products" on the detail page.
    Click    ${BACK_TO_PRODUCTS}

Catalogue Should Match Product Details
    [Documentation]    Opens each product from the catalogue in turn and compares the given ``fields``
    ...    (any of ``name``, ``price``, ``image``) of its catalogue card with its detail page.
    ...    Collects every mismatch before failing, so the message lists them all.
    [Arguments]    @{fields}
    ${names}=    Get Product Names
    VAR    @{mismatches}=    @{EMPTY}
    FOR    ${name}    IN    @{names}
        ${card}=    Get Product Card Details    ${name}
        Open Product Details    ${name}
        ${details}=    Get Opened Product Details
        FOR    ${field}    IN    @{fields}
            IF    $card[$field] != $details[$field]
                Append To List    ${mismatches}
                ...    ${name}: ${field} is "${card}[${field}]" in the catalogue, "${details}[${field}]" on its page
            END
        END
        Go Back To Products
    END
    Should Be Empty    ${mismatches}    msg=Catalogue and detail page disagree: ${mismatches}
