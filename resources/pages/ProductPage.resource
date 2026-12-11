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

Get Opened Product Name
    [Documentation]    Returns the product name shown on the detail page.
    ${name}=    Get Text    ${DETAIL_NAME}
    RETURN    ${name}

Add Product To Cart From Details
    [Documentation]    Clicks "Add to cart" on the detail page and verifies the button turns into "Remove".
    Click    ${DETAIL_ADD_BUTTON}
    Get Text    ${DETAIL_REMOVE_BUTTON}    ==    Remove

Go Back To Products
    [Documentation]    Clicks "Back to products" on the detail page.
    Click    ${BACK_TO_PRODUCTS}

Every Product Should Open Its Own Details
    [Documentation]    Opens each product from the catalogue in turn and verifies the detail page
    ...    shows that product. Collects every mismatch before failing, so the message lists them all.
    ${names}=    Get Product Names
    VAR    @{mismatches}=    @{EMPTY}
    FOR    ${name}    IN    @{names}
        Open Product Details    ${name}
        ${opened}=    Get Opened Product Name
        IF    $opened != $name
            Append To List    ${mismatches}    clicked "${name}", opened "${opened}"
        END
        Go Back To Products
    END
    Should Be Empty    ${mismatches}    msg=Wrong detail page: ${mismatches}
