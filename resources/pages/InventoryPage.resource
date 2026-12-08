*** Settings ***
Documentation    Page object for the SauceDemo product catalogue (inventory) page.

Library          Browser


*** Variables ***
${INVENTORY_TITLE}    [data-test="title"]
${INVENTORY_ITEM}     [data-test="inventory-item"]
${MENU_BUTTON}        id=react-burger-menu-btn
${LOGOUT_LINK}        [data-test="logout-sidebar-link"]


*** Keywords ***
Products Page Should Be Displayed
    [Documentation]    Verifies the catalogue page is shown with at least one product.
    Get Text    ${INVENTORY_TITLE}    ==    Products
    Wait For Elements State    ${INVENTORY_ITEM} >> nth=0    visible

Log Out
    [Documentation]    Logs out via the side menu.
    Click    ${MENU_BUTTON}
    Click    ${LOGOUT_LINK}
