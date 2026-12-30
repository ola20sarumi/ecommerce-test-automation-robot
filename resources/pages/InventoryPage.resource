*** Settings ***
Documentation    Page object for the SauceDemo product catalogue (inventory) page.

Library          Browser


*** Variables ***
${INVENTORY_PATH}          /inventory.html
${INVENTORY_TITLE}         [data-test="title"]
${INVENTORY_ITEM}          [data-test="inventory-item"]
${INVENTORY_ITEM_NAME}     [data-test="inventory-item-name"]
${INVENTORY_ITEM_PRICE}    [data-test="inventory-item-price"]
${INVENTORY_ITEM_IMAGE}    img.inventory_item_img
${ADD_TO_CART_BUTTON}      [data-test^="add-to-cart"]
${REMOVE_BUTTON}           [data-test^="remove"]
${SORT_DROPDOWN}           [data-test="product-sort-container"]
${MENU_BUTTON}             id=react-burger-menu-btn
${LOGOUT_LINK}             [data-test="logout-sidebar-link"]

${JS_TEXTS}                (elements) => elements.map(e => e.textContent.trim())
${JS_PRICES}               (elements) => elements.map(e => parseFloat(e.textContent.replace('$', '')))
${JS_IMAGE_SOURCES}        (elements) => elements.map(e => e.getAttribute('src'))


*** Keywords ***
Products Page Should Be Displayed
    [Documentation]    Verifies the catalogue page is shown with at least one product.
    Get Text    ${INVENTORY_TITLE}    ==    Products
    Wait For Elements State    ${INVENTORY_ITEM} >> nth=0    visible

Product Count Should Be
    [Documentation]    Verifies how many products the catalogue lists.
    [Arguments]    ${expected_count}
    Get Element Count    ${INVENTORY_ITEM}    ==    ${expected_count}

Sort Products By
    [Documentation]    Chooses a sort option by its visible label, e.g. ``Price (low to high)``.
    [Arguments]    ${option_label}
    Select Options By    ${SORT_DROPDOWN}    label    ${option_label}

Get Product Names
    [Documentation]    Returns the product names in the order they are displayed.
    ${names}=    Evaluate JavaScript    ${INVENTORY_ITEM_NAME}    ${JS_TEXTS}    all_elements=${TRUE}
    RETURN    ${names}

Get Product Prices
    [Documentation]    Returns the product prices (as numbers) in the order they are displayed.
    ${prices}=    Evaluate JavaScript    ${INVENTORY_ITEM_PRICE}    ${JS_PRICES}    all_elements=${TRUE}
    RETURN    ${prices}

Get Price Of Product
    [Documentation]    Returns the catalogue price of one product as a number.
    [Arguments]    ${product_name}
    ${product}=    Product Card    ${product_name}
    ${text}=    Get Text    ${product} >> ${INVENTORY_ITEM_PRICE}
    ${price}=    Convert To Number    ${text.replace('$', '')}
    RETURN    ${price}

Get Product Card Details
    [Documentation]    Returns the name, price (as shown, e.g. ``$29.99``) and image source of one
    ...    product card in the catalogue.
    [Arguments]    ${product_name}
    ${product}=    Product Card    ${product_name}
    ${price}=    Get Text    ${product} >> ${INVENTORY_ITEM_PRICE}
    ${image}=    Get Attribute    ${product} >> ${INVENTORY_ITEM_IMAGE}    src
    VAR    &{card}=    name=${product_name}    price=${price}    image=${image}
    RETURN    ${card}

Get Combined Price Of Products
    [Documentation]    Returns the sum of the catalogue prices of the given products.
    [Arguments]    @{product_names}
    VAR    ${total}=    ${0}
    FOR    ${name}    IN    @{product_names}
        ${price}=    Get Price Of Product    ${name}
        ${total}=    Evaluate    round($total + $price, 2)
    END
    RETURN    ${total}

Product Names Should Be Sorted
    [Documentation]    Verifies the displayed names are in ``ascending`` or ``descending`` order.
    [Arguments]    ${order}
    ${names}=    Get Product Names
    List Should Be Sorted    ${names}    ${order}

Product Prices Should Be Sorted
    [Documentation]    Verifies the displayed prices are in ``ascending`` or ``descending`` order.
    [Arguments]    ${order}
    ${prices}=    Get Product Prices
    List Should Be Sorted    ${prices}    ${order}

Every Product Should Have A Unique Image
    [Documentation]    Verifies no two products share the same image file.
    ${sources}=    Evaluate JavaScript    ${INVENTORY_ITEM_IMAGE}    ${JS_IMAGE_SOURCES}    all_elements=${TRUE}
    ${unique}=    Evaluate    sorted(set($sources))
    ${count}=    Get Length    ${sources}
    Length Should Be    ${unique}    ${count}
    ...    msg=${count} products share only these image(s): ${unique}

Add Product To Cart
    [Documentation]    Clicks "Add to cart" on the named product.
    [Arguments]    ${product_name}
    ${product}=    Product Card    ${product_name}
    Click    ${product} >> ${ADD_TO_CART_BUTTON}

Add Products To Cart
    [Documentation]    Adds each named product to the cart.
    [Arguments]    @{product_names}
    FOR    ${name}    IN    @{product_names}
        Add Product To Cart    ${name}
    END

Add Every Product To Cart
    [Documentation]    Adds every product in the catalogue to the cart.
    ${names}=    Get Product Names
    Add Products To Cart    @{names}

Open Product Details
    [Documentation]    Opens the detail page of the named product by clicking its name.
    [Arguments]    ${product_name}
    ${product}=    Product Card    ${product_name}
    Click    ${product} >> ${INVENTORY_ITEM_NAME}

Remove Product From Catalogue Page
    [Documentation]    Clicks "Remove" on the named product while on the catalogue page.
    [Arguments]    ${product_name}
    ${product}=    Product Card    ${product_name}
    Click    ${product} >> ${REMOVE_BUTTON}

Log Out
    [Documentation]    Logs out via the side menu.
    Click    ${MENU_BUTTON}
    Click    ${LOGOUT_LINK}

Product Card
    [Documentation]    Returns a locator for the product card whose name matches exactly.
    [Arguments]    ${product_name}
    RETURN    ${INVENTORY_ITEM}:has(${INVENTORY_ITEM_NAME}:text-is("${product_name}"))
