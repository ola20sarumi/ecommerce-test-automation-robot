*** Settings ***
Documentation    Page object for the three checkout steps: customer information,
...              order overview and order confirmation.

Library          String
Library          Browser
Library          ../../libraries/DataGenerator.py


*** Variables ***
${CHECKOUT_TITLE}         [data-test="title"]
${FIRST_NAME_INPUT}       [data-test="firstName"]
${LAST_NAME_INPUT}        [data-test="lastName"]
${POSTAL_CODE_INPUT}      [data-test="postalCode"]
${CONTINUE_BUTTON}        [data-test="continue"]
${CANCEL_BUTTON}          [data-test="cancel"]
${CHECKOUT_ERROR}         [data-test="error"]
${OVERVIEW_ITEM_NAME}     [data-test="inventory-item-name"]
${OVERVIEW_ITEM_PRICE}    [data-test="inventory-item-price"]
${ITEM_TOTAL_LABEL}       [data-test="subtotal-label"]
${TAX_LABEL}              [data-test="tax-label"]
${TOTAL_LABEL}            [data-test="total-label"]
${FINISH_BUTTON}          [data-test="finish"]
${COMPLETE_HEADER}        [data-test="complete-header"]
${BACK_HOME_BUTTON}       [data-test="back-to-products"]
${TAX_RATE}               0.08


*** Keywords ***
Customer Information Page Should Be Displayed
    [Documentation]    Verifies checkout step one is shown.
    Get Text    ${CHECKOUT_TITLE}    ==    Checkout: Your Information

Enter Customer Information
    [Documentation]    Fills the customer form without submitting it.
    [Arguments]    ${first_name}    ${last_name}    ${postal_code}
    Fill Text    ${FIRST_NAME_INPUT}    ${first_name}
    Fill Text    ${LAST_NAME_INPUT}    ${last_name}
    Fill Text    ${POSTAL_CODE_INPUT}    ${postal_code}

Enter Customer
    [Documentation]    Fills the form from a customer dictionary made by ``Generate Checkout Customer``.
    [Arguments]    ${customer}
    Enter Customer Information    ${customer}[first_name]    ${customer}[last_name]    ${customer}[postal_code]

Continue Checkout
    [Documentation]    Submits the customer form.
    Click    ${CONTINUE_BUTTON}

Cancel Checkout
    [Documentation]    Clicks "Cancel" on the customer information or the order overview page.
    Click    ${CANCEL_BUTTON}

Customer Form Should Contain
    [Documentation]    Verifies each field of the customer form holds what was typed.
    [Arguments]    ${customer}
    Get Property    ${FIRST_NAME_INPUT}    value    ==    ${customer}[first_name]
    Get Property    ${LAST_NAME_INPUT}    value    ==    ${customer}[last_name]
    Get Property    ${POSTAL_CODE_INPUT}    value    ==    ${customer}[postal_code]

Checkout Error Should Be
    [Documentation]    Verifies the validation message on the customer form.
    [Arguments]    ${expected_message}
    Get Text    ${CHECKOUT_ERROR}    ==    ${expected_message}

Checkout Should Reject Missing Details
    [Documentation]    Template keyword: submitting the form with the given values must
    ...    keep the user on step one and show ``expected_error``.
    [Arguments]    ${first_name}    ${last_name}    ${postal_code}    ${expected_error}
    Enter Customer Information    ${first_name}    ${last_name}    ${postal_code}
    Continue Checkout
    Checkout Error Should Be    ${expected_error}
    Customer Information Page Should Be Displayed

Go To Order Overview As New Customer
    [Documentation]    From the cart: starts checkout with a generated customer and
    ...    opens the order overview.
    Proceed To Checkout
    ${customer}=    Generate Checkout Customer
    Enter Customer    ${customer}
    Continue Checkout
    Order Overview Should Be Displayed

Order Overview Should Be Displayed
    [Documentation]    Verifies checkout step two (overview) is shown.
    Get Text    ${CHECKOUT_TITLE}    ==    Checkout: Overview

Order Overview Should List Exactly
    [Documentation]    Verifies the overview lists exactly the named products, in any order.
    [Arguments]    @{expected_products}
    ${actual}=    Evaluate JavaScript    ${OVERVIEW_ITEM_NAME}
    ...    (elements) => elements.map(e => e.textContent.trim())    all_elements=${TRUE}
    ${actual}=    Evaluate    sorted($actual)
    ${expected}=    Evaluate    sorted($expected_products)
    Lists Should Be Equal    ${actual}    ${expected}

Get Price From Label
    [Documentation]    Returns the amount from a summary label such as ``Item total: $29.99``.
    [Arguments]    ${locator}
    ${text}=    Get Text    ${locator}
    ${amount}=    Fetch From Right    ${text}    $
    ${amount}=    Convert To Number    ${amount}
    RETURN    ${amount}

Item Total Should Be
    [Documentation]    Verifies the "Item total" equals ``expected`` and the sum of the listed item prices.
    [Arguments]    ${expected}
    ${item_total}=    Get Price From Label    ${ITEM_TOTAL_LABEL}
    ${line_prices}=    Evaluate JavaScript    ${OVERVIEW_ITEM_PRICE}
    ...    (elements) => elements.map(e => parseFloat(e.textContent.replace('$', '')))    all_elements=${TRUE}
    ${line_sum}=    Evaluate    round(sum($line_prices), 2)
    Should Be Equal As Numbers    ${item_total}    ${line_sum}
    ...    msg=Item total ${item_total} is not the sum of the item prices (${line_sum}).
    Should Be Equal As Numbers    ${item_total}    ${expected}
    ...    msg=Item total ${item_total} does not match the catalogue prices (${expected}).

Tax Should Be Charged At Standard Rate
    [Documentation]    Verifies tax equals the item total times ``${TAX_RATE}``, rounded to the cent.
    ${item_total}=    Get Price From Label    ${ITEM_TOTAL_LABEL}
    ${tax}=    Get Price From Label    ${TAX_LABEL}
    ${expected_tax}=    Evaluate
    ...    decimal.Decimal(str($item_total * float($TAX_RATE))).quantize(decimal.Decimal('0.01'), 'ROUND_HALF_UP')
    ...    modules=decimal
    ${expected_tax}=    Convert To Number    ${expected_tax}
    Should Be Equal As Numbers    ${tax}    ${expected_tax}
    ...    msg=Tax ${tax} is not ${TAX_RATE} x ${item_total} (${expected_tax}).

Order Total Should Equal Item Total Plus Tax
    [Documentation]    Verifies Total = Item total + Tax, to the cent.
    ${item_total}=    Get Price From Label    ${ITEM_TOTAL_LABEL}
    ${tax}=    Get Price From Label    ${TAX_LABEL}
    ${total}=    Get Price From Label    ${TOTAL_LABEL}
    ${expected_total}=    Evaluate    round($item_total + $tax, 2)
    Should Be Equal As Numbers    ${total}    ${expected_total}
    ...    msg=Total ${total} is not item total ${item_total} + tax ${tax}.

Finish Order
    [Documentation]    Clicks "Finish" on the overview page.
    Click    ${FINISH_BUTTON}

Order Confirmation Should Be Displayed
    [Documentation]    Verifies the order-complete page is shown.
    Get Text    ${COMPLETE_HEADER}    ==    Thank you for your order!

Go Back Home
    [Documentation]    Clicks "Back Home" on the order confirmation page.
    Click    ${BACK_HOME_BUTTON}
