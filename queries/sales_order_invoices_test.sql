WITH date_params AS (
    SELECT 
        '2026-08-01 00:00:00' AS p_start_date,
        '2026-08-31 23:59:59' AS p_end_date
    FROM dual
)
SELECT
    start_date,
    end_date,
    inventory_item_id,
    order_number,
    header_id,
    line_id,
    promise_date,
    excise_invoice_no,
    excise_invoice_date,
    regions,
    ordered_item,
    description,
    hsn_code,
    subcategory,
    category,
    short_code,
    customer_name,
    name,
    buyer,
    buyer_state,
    consignee,
    customer_type,
    account_number,
    region,
    buyer_sector,
    buyer_segment,
    cons_region,
    cons_sector,
    cons_segment,
    quantity,
    uom,
    unit_selling_price,
    unit_list_price,
    packing_and_forwarding,
    inspection_charges,
    order_processing_charges,
    other_sur_charge,
    discount,
    other,
    trx_number,
    item_cost,
    current_item_cost,
    assessable_value,
    cst,
    excise,
    vat,
    total,
    igst_name,
    igst_amt,
    cgst_name,
    cgst_amt,
    sgst_name,
    sgst_amt,
    tcs_name,
    tcs_amt,
    tan_no,
    st_reg_no,
    cst_reg_no,
    vat_reg_no,
    con_gst,
    buyer_gst,
    cons_state,
    ( item_cost * quantity )                                                                                material_value,
    ( current_item_cost * quantity )                                                                        current_material_value,
    round(((item_cost * quantity) /(nvl(assessable_value, 0) - nvl(discount, 0))) * 100)                    AS "MCAV",
    ( nvl(assessable_value, 0) - nvl(discount, 0) )                                                         AS "AV_WITHOUT_DISC",
    ( nvl(assessable_value, 0) + nvl(igst_amt, 0) + nvl(sgst_amt, 0) + nvl(cgst_amt, 0) + nvl(tcs_amt, 0) ) grand_total
FROM
    (
        SELECT
            dp.p_start_date                                         start_date,
            dp.p_end_date                                           end_date,
            msi.attribute24                                         hsn_code,
            msi.inventory_item_id,
            oeh.order_number,
            oeh.header_id,
            oel.line_id,
            to_char(oel.promise_date, 'dd-mon-yyyy')                promise_date,
            xtd.invoice_number                                      excise_invoice_no,
            to_char(xtd.transaction_date, 'dd-mon-yyyy')            excise_invoice_date,
            decode(msi.organization_id, 82, 'KHOPOLI', 84, 'PUNE')  "REGIONS",
            msi.segment1                                            ordered_item,
            msi.description,
            (
                SELECT
                    concatenated_segments
                FROM
                    apps.mtl_categories_b_kfv mc,
                    apps.mtl_item_categories  i,
                    apps.mtl_category_sets_tl j
                WHERE
                        mc.category_id = i.category_id
                    AND i.inventory_item_id = msi.inventory_item_id
                    AND i.organization_id = 83
                    AND i.category_set_id = j.category_set_id
                    AND j.category_set_name = 'XXHHL_RM_CATEGORIES'
            )                                                       subcategory,
            (
                SELECT
                    concatenated_segments
                FROM
                    apps.mtl_categories_b_kfv mc,
                    apps.mtl_item_categories  i,
                    apps.mtl_category_sets_tl j
                WHERE
                        mc.category_id = i.category_id
                    AND i.inventory_item_id = msi.inventory_item_id
                    AND i.organization_id = 83
                    AND i.category_set_id = j.category_set_id
                    AND j.category_set_name = 'XXHHL_ITEM_CATEGORY'
            )                                                       category,
            (
                CASE
                    WHEN ot.name = 'SP Line'       THEN
                        'SPR'
                    WHEN ot.name = 'Internal line' THEN
                        'INT'
                    ELSE
                        ( substr(oel.ordered_item, 1, 3) )
                END
            )                                                       short_code,
            ot.name,
            hp_ship.party_name                                      customer_name,
            hp_ship.party_name
            || ' '
            || bill_loc.address1
            || bill_loc.address2
            || bill_loc.address3
            || bill_loc.address4
            || ' '
            || bill_loc.city
            || ' '
            || bill_loc.state
            || ' '
            || bill_loc.postal_code                                 buyer,
            bill_loc.state                                          buyer_state,
            (
                CASE
                    WHEN su_ship.attribute5 = 'Y' THEN
                        hp_ship.party_name
                        || ' '
                        || ship_loc.address1
                        || ship_loc.address2
                        || ship_loc.address3
                        || ship_loc.address4
                        || ' '
                        || ship_loc.city
                        || ' '
                        || ship_loc.state
                        || ' '
                        || ship_loc.postal_code
                    WHEN su_ship.attribute5 IS NULL THEN
                        ship_loc.address1
                        || ship_loc.address2
                        || ship_loc.address3
                        || ship_loc.address4
                        || ' '
                        || ship_loc.city
                        || ' '
                        || ship_loc.state
                        || ' '
                        || ship_loc.postal_code
                END
            )                                                       consignee,
            hca_ship.attribute1                                     customer_type,
            hca_ship.account_number                                 account_number,
            raa_ship.attribute2                                     region,
            raa_ship.attribute3                                     buyer_sector,
            raa_ship.attribute4                                     buyer_segment,
            su_ship.attribute1                                      cons_region,
            su_ship.attribute2                                      cons_sector,
            su_ship.attribute3                                      cons_segment,
            rctla.quantity_invoiced                                 quantity,
            msi.primary_unit_of_measure                             uom,
            rctla.unit_selling_price                                unit_selling_price,
            oel.unit_list_price,
            ( rctla.quantity_invoiced * (
                SELECT
                    SUM(nvl(a.adjusted_amount, 0))
                FROM
                    apps.oe_price_adjustments_v a,
                    apps.qp_list_lines          b
                WHERE
                        a.header_id = oeh.header_id
                    AND a.line_id = oel.line_id
                    AND a.adjustment_type_code = 'SUR'
                    AND a.applied_flag = 'Y'
                    AND b.list_header_id = a.list_header_id
                    AND b.list_line_id = a.list_line_id
                    AND b.attribute1 = 'Packing and Forwarding'
            ) )                                                     packing_and_forwarding,
            ( rctla.quantity_invoiced * (
                SELECT
                    SUM(nvl(a.adjusted_amount, 0))
                FROM
                    apps.oe_price_adjustments_v a,
                    apps.qp_list_lines          b
                WHERE
                        a.header_id = oeh.header_id
                    AND a.line_id = oel.line_id
                    AND a.adjustment_type_code = 'SUR'
                    AND a.applied_flag = 'Y'
                    AND b.list_header_id = a.list_header_id
                    AND b.list_line_id = a.list_line_id
                    AND b.attribute1 = 'Inspection Charges'
            ) )                                                     inspection_charges,
            ( rctla.quantity_invoiced * (
                SELECT
                    SUM(nvl(a.adjusted_amount, 0))
                FROM
                    apps.oe_price_adjustments_v a,
                    apps.qp_list_lines          b
                WHERE
                        a.header_id = oeh.header_id
                    AND a.line_id = oel.line_id
                    AND a.adjustment_type_code = 'SUR'
                    AND a.applied_flag = 'Y'
                    AND b.list_header_id = a.list_header_id
                    AND b.list_line_id = a.list_line_id
                    AND b.attribute1 = 'Order Processing Charges'
            ) )                                                     order_processing_charges,
            ( rctla.quantity_invoiced * (
                SELECT
                    SUM(nvl(a.adjusted_amount, 0))
                FROM
                    apps.oe_price_adjustments_v a,
                    apps.qp_list_lines          b
                WHERE
                        a.header_id = oeh.header_id
                    AND a.line_id = oel.line_id
                    AND a.adjustment_type_code = 'SUR'
                    AND a.applied_flag = 'Y'
                    AND b.list_header_id = a.list_header_id
                    AND b.list_line_id = a.list_line_id
                    AND b.attribute1 IS NULL
            ) )                                                     other_sur_charge,
            ( rctla.quantity_invoiced * (
                SELECT
                    SUM(adjusted_amount)
                FROM
                    apps.oe_price_adjustments_v
                WHERE
                        header_id = oeh.header_id
                    AND line_id = oel.line_id
                    AND adjustment_type_code = 'DIS'
                    AND applied_flag = 'Y'
            ) )                                                     "DISCOUNT",
            ( rctla.quantity_invoiced * (
                SELECT
                    SUM(adjusted_amount)
                FROM
                    apps.oe_price_adjustments_v
                WHERE
                        header_id = oeh.header_id
                    AND line_id = oel.line_id
                    AND adjustment_type_code NOT IN ( 'DIS', 'SUR' )
            ) )                                                     other,
            rcta.trx_number                                         "TRX_NUMBER",
            NULL                                                    "ITEM_COST",
            NULL                                                    "CURRENT_ITEM_COST",
            ( rctla.quantity_invoiced * rctla.unit_selling_price )  assessable_value,
            NULL                                                    "CST",
            NULL                                                    "EXCISE",
            NULL                                                    "VAT",
            xtd.assessable_value                                    "TOTAL",
            (
                SELECT
                    jtl.tax_rate_code
                FROM
                    apps.jai_tax_lines jtl
                WHERE
                        jtl.tax_rate_code LIKE 'IGST%'
                    AND jtl.trx_id = xtd.trx_id
                    AND jtl.trx_line_id = xtd.trx_line_id
            )                                                       "IGST_NAME",
            (
                SELECT
                    jtl.rounded_tax_amt_fun_curr
                FROM
                    apps.jai_tax_lines jtl
                WHERE
                        jtl.tax_rate_code LIKE 'IGST%'
                    AND jtl.trx_id = xtd.trx_id
                    AND jtl.trx_line_id = xtd.trx_line_id
            )                                                       "IGST_AMT",
            (
                SELECT
                    jtl.tax_rate_code
                FROM
                    apps.jai_tax_lines jtl
                WHERE
                        jtl.tax_rate_code LIKE 'CGST%'
                    AND jtl.trx_id = xtd.trx_id
                    AND jtl.trx_line_id = xtd.trx_line_id
            )                                                       "CGST_NAME",
            (
                SELECT
                    jtl.rounded_tax_amt_fun_curr
                FROM
                    apps.jai_tax_lines jtl
                WHERE
                        jtl.tax_rate_code LIKE 'CGST%'
                    AND jtl.trx_id = xtd.trx_id
                    AND jtl.trx_line_id = xtd.trx_line_id
            )                                                       "CGST_AMT",
            (
                SELECT
                    jtl.tax_rate_code
                FROM
                    apps.jai_tax_lines jtl
                WHERE
                        jtl.tax_rate_code LIKE 'SGST%'
                    AND jtl.trx_id = xtd.trx_id
                    AND jtl.trx_line_id = xtd.trx_line_id
            )                                                       "SGST_NAME",
            (
                SELECT
                    jtl.rounded_tax_amt_fun_curr
                FROM
                    apps.jai_tax_lines jtl
                WHERE
                        jtl.tax_rate_code LIKE 'SGST%'
                    AND jtl.trx_id = xtd.trx_id
                    AND jtl.trx_line_id = xtd.trx_line_id
            )                                                       "SGST_AMT",
            (
                SELECT
                    jtl.tax_rate_code
                FROM
                    apps.jai_tax_lines jtl
                WHERE
                        jtl.tax_rate_code LIKE 'TCS%'
                    AND jtl.trx_id = xtd.trx_id
                    AND jtl.trx_line_id = xtd.trx_line_id
            )                                                       "TCS_NAME",
            (
                SELECT
                    jtl.rounded_tax_amt_fun_curr
                FROM
                    apps.jai_tax_lines jtl
                WHERE
                        jtl.tax_rate_code LIKE 'TCS%'
                    AND jtl.trx_id = xtd.trx_id
                    AND jtl.trx_line_id = xtd.trx_line_id
            )                                                       "TCS_AMT",
            NULL                                                    tan_no,
            NULL                                                    st_reg_no,
            NULL                                                    cst_reg_no,
            NULL                                                    vat_reg_no,
            su_ship.attribute6                                      con_gst,
            su_bill.attribute6                                      buyer_gst,
            ship_loc.state                                          cons_state
        FROM
            apps.ra_customer_trx_all           rcta,
            apps.ra_cust_trx_line_gl_dist_all  rctlgd,
            apps.ra_cust_trx_types_all         rctt,
            apps.hz_cust_accounts              hca_ship,
            apps.hz_parties                    hp_ship,
            apps.hz_cust_acct_sites_all        raa_ship,
            apps.hz_party_sites                raa_ship_ps,
            apps.hz_locations                  ship_loc,
            apps.hz_cust_site_uses_all         su_ship,
            apps.hz_cust_accounts              hca_bill,
            apps.hz_parties                    hp_bill,
            apps.hz_cust_acct_sites_all        raa_bill,
            apps.hz_party_sites                raa_bill_ps,
            apps.hz_locations                  bill_loc,
            apps.hz_cust_site_uses_all         su_bill,
            apps.ra_customer_trx_lines_all     rctla,
            apps.oe_order_headers_all          oeh,
            apps.oe_order_lines_all            oel,
            apps.jai_cmn_cus_addresses         jca1,
            apps.jai_cmn_cus_addresses         jca,
            apps.mtl_system_items_b            msi,
            apps.oe_transaction_types_tl       ot,
            apps.xxhhl_service_invoice_details xtd,
            date_params                        dp
        WHERE
                1 = 1
            AND rctla.customer_trx_id = rcta.customer_trx_id
            AND rctlgd.customer_trx_id = rcta.customer_trx_id
            AND 'REC' = rctlgd.account_class
            AND 'Y' = rctlgd.latest_rec_flag
            AND rcta.cust_trx_type_id = rctt.cust_trx_type_id
            AND rctt.type <> 'BR'
            AND rctt.org_id = rcta.org_id
            AND rcta.ship_to_customer_id = hca_ship.cust_account_id
            AND hca_ship.party_id = hp_ship.party_id
            AND rcta.ship_to_site_use_id = su_ship.site_use_id
            AND su_ship.cust_acct_site_id = raa_ship.cust_acct_site_id
            AND raa_ship.party_site_id = raa_ship_ps.party_site_id
            AND ship_loc.location_id  = raa_ship_ps.location_id
            AND rcta.bill_to_customer_id = hca_bill.cust_account_id
            AND hca_bill.party_id = hp_bill.party_id
            AND rcta.bill_to_site_use_id = su_bill.site_use_id
            AND su_bill.cust_acct_site_id = raa_bill.cust_acct_site_id
            AND raa_bill.party_site_id = raa_bill_ps.party_site_id
            AND bill_loc.location_id  = raa_bill_ps.location_id
            AND rctla.interface_line_attribute6 = to_char(oel.line_id)
            AND rctla.customer_trx_line_id = xtd.trx_line_id
            AND rctla.customer_trx_id = xtd.trx_id
            AND oel.header_id = xtd.header_id
            AND oel.line_id = xtd.line_id
            AND jca.customer_id (+) = hca_ship.cust_account_id
            AND jca.address_id (+) = su_ship.cust_acct_site_id
            AND jca1.customer_id (+) = hca_bill.cust_account_id
            AND jca1.address_id (+) = su_bill.cust_acct_site_id
            AND rctla.inventory_item_id = msi.inventory_item_id
            AND msi.organization_id = oel.ship_from_org_id
            AND msi.organization_id <> 83
            AND oeh.header_id = oel.header_id
            AND oeh.org_id = 81
            AND oel.line_type_id = ot.transaction_type_id
            AND ot.name = 'Service Line'
            AND ( trunc(rcta.trx_date) BETWEEN trunc(TO_DATE(dp.p_start_date, 'YYYY-MM-DD HH24:MI:SS')) AND trunc(TO_DATE(dp.p_end_date, 'YYYY-MM-DD HH24:MI:SS'))
                  OR trunc(xtd.transaction_date) BETWEEN trunc(TO_DATE(dp.p_start_date, 'YYYY-MM-DD HH24:MI:SS')) AND trunc(TO_DATE(dp.p_end_date, 'YYYY-MM-DD HH24:MI:SS')) )
        UNION ALL
        SELECT
            dp.p_start_date                                         start_date,
            dp.p_end_date                                           end_date,
            msi.attribute24                                         hsn_code,
            msi.inventory_item_id,
            oeh.order_number,
            oeh.header_id,
            oel.line_id,
            to_char(oel.promise_date, 'dd-mon-yyyy')                promise_date,
            jow.invoice_number                                      excise_invoice_no,
            to_char(jow.transaction_date, 'dd-mon-yyyy')            excise_invoice_date,
            decode(oel.ship_from_org_id, 82, 'KHOPOLI', 84, 'PUNE') "REGIONS",
            msi.segment1                                            ordered_item,
            msi.description,
            (
                SELECT
                    concatenated_segments
                FROM
                    apps.mtl_categories_b_kfv mc,
                    apps.mtl_item_categories  i,
                    apps.mtl_category_sets_tl j
                WHERE
                        mc.category_id = i.category_id
                    AND i.inventory_item_id = msi.inventory_item_id
                    AND i.organization_id = 83
                    AND i.category_set_id = j.category_set_id
                    AND j.category_set_name = 'XXHHL_RM_CATEGORIES'
            )                                                       subcategory,
            (
                SELECT
                    concatenated_segments
                FROM
                    apps.mtl_categories_b_kfv mc,
                    apps.mtl_item_categories  i,
                    apps.mtl_category_sets_tl j
                WHERE
                        mc.category_id = i.category_id
                    AND i.inventory_item_id = msi.inventory_item_id
                    AND i.organization_id = 83
                    AND i.category_set_id = j.category_set_id
                    AND j.category_set_name = 'XXHHL_ITEM_CATEGORY'
            )                                                       category,
            (
                CASE
                    WHEN ot.name = 'SP Line'       THEN
                        'SPR'
                    WHEN ot.name = 'Internal line' THEN
                        'INT'
                    ELSE
                        ( substr(oel.ordered_item, 1, 3) )
                END
            )                                                       short_code,
            ot.name,
            (
                SELECT
                    hzpb1.party_name buyer
                FROM
                    apps.hz_parties             hzpb1,
                    apps.hz_cust_accounts_all   hzcab1,
                    apps.hz_cust_site_uses_all  bill_su1,
                    apps.hz_party_sites         bill_ps1,
                    apps.hz_locations           bill_loc1,
                    apps.hz_cust_acct_sites_all bill_cas1
                WHERE
                        hzpb1.party_id = hzcab1.party_id
                    AND hzcab1.cust_account_id = bill_cas1.cust_account_id (+)
                    AND bill_cas1.party_site_id = bill_ps1.party_site_id
                    AND bill_loc1.location_id = bill_ps1.location_id
                    AND bill_su1.site_use_id = oeh.invoice_to_org_id
                    AND bill_su1.cust_acct_site_id = bill_cas1.cust_acct_site_id
            )                                                       customer_name,
            (
                SELECT
                    hzpb1.party_name
                    || ' '
                    || bill_loc1.address1
                    || ' '
                    || bill_loc1.address2
                    || ' '
                    || bill_loc1.address3
                    || ' '
                    || bill_loc1.address4
                    || ' '
                    || bill_loc1.city
                    || ' '
                    || bill_loc1.state
                    || ' '
                    || bill_loc1.postal_code buyer
                FROM
                    apps.hz_parties             hzpb1,
                    apps.hz_cust_accounts_all   hzcab1,
                    apps.hz_cust_site_uses_all  bill_su1,
                    apps.hz_party_sites         bill_ps1,
                    apps.hz_locations           bill_loc1,
                    apps.hz_cust_acct_sites_all bill_cas1
                WHERE
                        hzpb1.party_id = hzcab1.party_id
                    AND hzcab1.cust_account_id = bill_cas1.cust_account_id (+)
                    AND bill_cas1.party_site_id = bill_ps1.party_site_id
                    AND bill_loc1.location_id = bill_ps1.location_id
                    AND bill_su1.site_use_id = oeh.invoice_to_org_id
                    AND bill_su1.cust_acct_site_id = bill_cas1.cust_acct_site_id
            )                                                       buyer,
            (
                SELECT
                    bill_loc1.state buyer
                FROM
                    apps.hz_parties             hzpb1,
                    apps.hz_cust_accounts_all   hzcab1,
                    apps.hz_cust_site_uses_all  bill_su1,
                    apps.hz_party_sites         bill_ps1,
                    apps.hz_locations           bill_loc1,
                    apps.hz_cust_acct_sites_all bill_cas1
                WHERE
                        hzpb1.party_id = hzcab1.party_id
                    AND hzcab1.cust_account_id = bill_cas1.cust_account_id (+)
                    AND bill_cas1.party_site_id = bill_ps1.party_site_id
                    AND bill_loc1.location_id = bill_ps1.location_id
                    AND bill_su1.site_use_id = oeh.invoice_to_org_id
                    AND bill_su1.cust_acct_site_id = bill_cas1.cust_acct_site_id
            )                                                       buyer_state,
            (
                CASE
                    WHEN ship_su.attribute5 = 'Y' THEN
                        ship_loc.address2
                        || ' '
                        || ship_loc.city
                        || ' '
                        || ship_loc.state
                        || ' '
                        || ship_loc.postal_code
                        || ' '
                        || ship_loc.country
                    ELSE
                        ship_loc.address1
                        || ' '
                        || ship_loc.address2
                        || ' '
                        || ship_loc.city
                        || ' '
                        || ship_loc.state
                        || ' '
                        || ship_loc.postal_code
                        || ' '
                        || ship_loc.country
                END
            )                                                       consignee,
            cust_acct.attribute1                                    customer_type,
            cust_acct.account_number                                account_number,
            cust_acct.attribute2                                    region,
            cust_acct.attribute3                                    buyer_sector,
            cust_acct.attribute4                                    buyer_segment,
            ship_su.attribute1                                      cons_region,
            ship_su.attribute2                                      cons_sector,
            ship_su.attribute3                                      cons_segment,
            jow.quantity,
            msi.primary_unit_of_measure                             uom,
            oel.unit_selling_price,
            oel.unit_list_price,
            ( jow.quantity * (
                SELECT
                    SUM(nvl(a.adjusted_amount, 0))
                FROM
                    apps.oe_price_adjustments_v a,
                    apps.qp_list_lines          b
                WHERE
                        a.header_id = oeh.header_id
                    AND a.line_id = oel.line_id
                    AND a.adjustment_type_code = 'SUR'
                    AND a.applied_flag = 'Y'
                    AND b.list_header_id = a.list_header_id
                    AND b.list_line_id = a.list_line_id
                    AND b.attribute1 = 'Packing and Forwarding'
            ) )                                                     packing_and_forwarding,
            ( jow.quantity * (
                SELECT
                    SUM(nvl(a.adjusted_amount, 0))
                FROM
                    apps.oe_price_adjustments_v a,
                    apps.qp_list_lines          b
                WHERE
                        a.header_id = oeh.header_id
                    AND a.line_id = oel.line_id
                    AND a.adjustment_type_code = 'SUR'
                    AND a.applied_flag = 'Y'
                    AND b.list_header_id = a.list_header_id
                    AND b.list_line_id = a.list_line_id
                    AND b.attribute1 = 'Inspection Charges'
            ) )                                                     inspection_charges,
            ( jow.quantity * (
                SELECT
                    SUM(nvl(a.adjusted_amount, 0))
                FROM
                    apps.oe_price_adjustments_v a,
                    apps.qp_list_lines          b
                WHERE
                        a.header_id = oeh.header_id
                    AND a.line_id = oel.line_id
                    AND a.adjustment_type_code = 'SUR'
                    AND a.applied_flag = 'Y'
                    AND b.list_header_id = a.list_header_id
                    AND b.list_line_id = a.list_line_id
                    AND b.attribute1 = 'Order Processing Charges'
            ) )                                                     order_processing_charges,
            ( jow.quantity * (
                SELECT
                    SUM(nvl(a.adjusted_amount, 0))
                FROM
                    apps.oe_price_adjustments_v a,
                    apps.qp_list_lines          b
                WHERE
                        a.header_id = oeh.header_id
                    AND a.line_id = oel.line_id
                    AND a.adjustment_type_code = 'SUR'
                    AND a.applied_flag = 'Y'
                    AND b.list_header_id = a.list_header_id
                    AND b.list_line_id = a.list_line_id
                    AND b.attribute1 IS NULL
            ) )                                                     other_sur_charge,
            ( jow.quantity * (
                SELECT
                    SUM(adjusted_amount)
                FROM
                    apps.oe_price_adjustments_v
                WHERE
                        header_id = oeh.header_id
                    AND line_id = oel.line_id
                    AND adjustment_type_code = 'DIS'
                    AND applied_flag = 'Y'
            ) )                                                     "DISCOUNT",
            ( jow.quantity * (
                SELECT
                    SUM(adjusted_amount)
                FROM
                    apps.oe_price_adjustments_v
                WHERE
                        header_id = oeh.header_id
                    AND line_id = oel.line_id
                    AND adjustment_type_code NOT IN ( 'DIS', 'SUR' )
            ) )                                                     other,
            (
                SELECT DISTINCT
                    ct.trx_number
                FROM
                    apps.ra_customer_trx_all       ct,
                    apps.ra_customer_trx_lines_all rct
                WHERE
                        ct.customer_trx_id = rct.customer_trx_id
                    AND rct.sales_order = to_char(oeh.order_number)
                    AND oel.line_id = rct.interface_line_attribute6
            )                                                       "TRX_NUMBER",
            (
                SELECT
                    ROUND(mmt.actual_cost, 2)
                FROM
                    apps.mtl_material_transactions mmt
                WHERE
                        mmt.trx_source_line_id = oel.line_id
                    AND mmt.inventory_item_id = oel.inventory_item_id
                    AND mmt.organization_id = oel.ship_from_org_id
                    AND ROWNUM = 1
            )                                                       "ITEM_COST",
            round(cic.item_cost, 2)                                 "CURRENT_ITEM_COST",
            ( jow.assessable_value * jow.quantity )                 assessable_value,
            (
                SELECT
                    SUM(jaio.tax_amount)
                FROM
                    apps.jai_om_wsh_line_taxes jaio,
                    apps.jai_cmn_taxes_all     jait
                WHERE
                        jait.tax_id = jaio.tax_id
                    AND jow.delivery_detail_id = jaio.delivery_detail_id
                    AND jait.tax_type = 'CST'
            )                                                       "CST",
            (
                SELECT
                    SUM(jaio.tax_amount)
                FROM
                    apps.jai_om_wsh_line_taxes jaio,
                    apps.jai_cmn_taxes_all     jait
                WHERE
                        jait.tax_id = jaio.tax_id
                    AND jow.delivery_detail_id = jaio.delivery_detail_id
                    AND jait.tax_type = 'Excise'
            )                                                       "EXCISE",
            (
                SELECT
                    SUM(jaio.tax_amount)
                FROM
                    apps.jai_om_wsh_line_taxes jaio,
                    apps.jai_cmn_taxes_all     jait
                WHERE
                        jait.tax_id = jaio.tax_id
                    AND jow.delivery_detail_id = jaio.delivery_detail_id
                    AND jait.tax_type = 'VALUE ADDED TAX'
            )                                                       "VAT",
            (
                SELECT
                    SUM(jaio.tax_amount)
                FROM
                    apps.jai_om_wsh_line_taxes jaio,
                    apps.jai_cmn_taxes_all     jait
                WHERE
                        jait.tax_id = jaio.tax_id
                    AND jow.delivery_detail_id = jaio.delivery_detail_id
                    AND jait.tax_type NOT IN ( 'CST', 'Excise', 'VALUE ADDED TAX' )
            )                                                       "TOTAL",
            (
                SELECT
                    tax_rate_code
                FROM
                    apps.jai_tax_lines
                WHERE
                        tax_rate_code LIKE 'IGST%'
                    AND tax_invoice_num IS NOT NULL
                    AND trx_line_id = jow.delivery_detail_id
                    AND ref_doc_trx_id = jow.header_id
                    AND ref_doc_line_id = jow.line_id
            )                                                       "IGST_NAME",
            (
                SELECT
                    rounded_tax_amt_fun_curr
                FROM
                    apps.jai_tax_lines
                WHERE
                        tax_rate_code LIKE 'IGST%'
                    AND tax_invoice_num IS NOT NULL
                    AND trx_line_id = jow.delivery_detail_id
                    AND ref_doc_trx_id = jow.header_id
                    AND ref_doc_line_id = jow.line_id
            )                                                       "IGST_AMT",
            (
                SELECT
                    tax_rate_code
                FROM
                    apps.jai_tax_lines
                WHERE
                        tax_rate_code LIKE 'CGST%'
                    AND tax_invoice_num IS NOT NULL
                    AND trx_line_id = jow.delivery_detail_id
                    AND ref_doc_trx_id = jow.header_id
                    AND ref_doc_line_id = jow.line_id
            )                                                       "CGST_NAME",
            (
                SELECT
                    rounded_tax_amt_fun_curr
                FROM
                    apps.jai_tax_lines
                WHERE
                        tax_rate_code LIKE 'CGST%'
                    AND tax_invoice_num IS NOT NULL
                    AND trx_line_id = jow.delivery_detail_id
                    AND ref_doc_trx_id = jow.header_id
                    AND ref_doc_line_id = jow.line_id
            )                                                       "CGST_AMT",
            (
                SELECT
                    tax_rate_code
                FROM
                    apps.jai_tax_lines
                WHERE
                        tax_rate_code LIKE 'SGST%'
                    AND tax_invoice_num IS NOT NULL
                    AND trx_line_id = jow.delivery_detail_id
                    AND ref_doc_trx_id = jow.header_id
                    AND ref_doc_line_id = jow.line_id
            )                                                       "SGST_NAME",
            (
                SELECT
                    rounded_tax_amt_fun_curr
                FROM
                    apps.jai_tax_lines
                WHERE
                        tax_rate_code LIKE 'SGST%'
                    AND tax_invoice_num IS NOT NULL
                    AND trx_line_id = jow.delivery_detail_id
                    AND ref_doc_trx_id = jow.header_id
                    AND ref_doc_line_id = jow.line_id
            )                                                       "SGST_AMT",
            (
                SELECT
                    tax_rate_code
                FROM
                    apps.jai_tax_lines
                WHERE
                        tax_rate_code LIKE 'TCS%'
                    AND tax_invoice_num IS NOT NULL
                    AND trx_line_id = jow.delivery_detail_id
                    AND ref_doc_trx_id = jow.header_id
                    AND ref_doc_line_id = jow.line_id
            )                                                       "TCS_NAME",
            (
                SELECT
                    rounded_tax_amt_fun_curr
                FROM
                    apps.jai_tax_lines
                WHERE
                        tax_rate_code LIKE 'TCS%'
                    AND tax_invoice_num IS NOT NULL
                    AND trx_line_id = jow.delivery_detail_id
                    AND ref_doc_trx_id = jow.header_id
                    AND ref_doc_line_id = jow.line_id
            )                                                       "TCS_AMT",
            (
                SELECT
                    nvl(jca.tan_no, ' ')
                FROM
                    apps.jai_cmn_cus_addresses jca
                WHERE
                        jca.customer_id = hzca.cust_account_id
                    AND jca.address_id = ship_su.cust_acct_site_id
            )                                                       tan_no,
            (
                SELECT
                    nvl(jca.st_reg_no, ' ')
                FROM
                    apps.jai_cmn_cus_addresses jca
                WHERE
                        jca.customer_id = hzca.cust_account_id
                    AND jca.address_id = ship_su.cust_acct_site_id
            )                                                       st_reg_no,
            (
                SELECT
                    nvl(jca.cst_reg_no, ' ')
                FROM
                    apps.jai_cmn_cus_addresses jca
                WHERE
                        jca.customer_id = hzca.cust_account_id
                    AND jca.address_id = ship_su.cust_acct_site_id
            )                                                       cst_reg_no,
            (
                SELECT
                    nvl(jca.vat_reg_no, ' ')
                FROM
                    apps.jai_cmn_cus_addresses jca
                WHERE
                        jca.customer_id = hzca.cust_account_id
                    AND jca.address_id = ship_su.cust_acct_site_id
            )                                                       vat_reg_no,
            ship_su.attribute6                                      con_gst,
            (
                SELECT
                    bill_su.attribute6
                FROM
                    apps.oe_order_headers_all   oehs,
                    apps.hz_cust_site_uses_all  bill_su,
                    apps.hz_cust_acct_sites_all bill_cas,
                    apps.hz_party_sites         bill_ps,
                    apps.hz_locations           bill_loc
                WHERE
                        oehs.header_id = oeh.header_id
                    AND oehs.invoice_to_org_id = bill_su.site_use_id
                    AND bill_su.cust_acct_site_id = bill_cas.cust_acct_site_id (+)
                    AND bill_cas.party_site_id = bill_ps.party_site_id (+)
                    AND bill_loc.location_id (+) = bill_ps.location_id
            )                                                       buyer_gst,
            ship_loc.state                                          cons_state
        FROM
            apps.xxhhl_invoice_details   jow,
            apps.oe_order_headers_all    oeh,
            apps.oe_order_lines_all      oel,
            apps.hz_parties              cust,
            apps.hz_cust_accounts        cust_acct,
            apps.mtl_system_items_b      msi,
            apps.cst_item_costs          cic,
            apps.oe_transaction_types_tl ot,
            apps.hz_cust_accounts_all    hzca,
            apps.hz_cust_site_uses_all   ship_su,
            apps.hz_party_sites          ship_ps,
            apps.hz_locations            ship_loc,
            apps.hz_cust_acct_sites_all  ship_cas,
            date_params                  dp
        WHERE
                oeh.header_id = oel.header_id
            AND oeh.org_id = 81
            AND jow.line_id = oel.line_id
            AND oeh.header_id = jow.header_id
            AND oeh.sold_to_org_id = cust_acct.cust_account_id (+)
            AND cust_acct.party_id = cust.party_id (+)
            AND cust.party_id = hzca.party_id
            AND oeh.sold_to_org_id = hzca.cust_account_id (+)
            AND oeh.ship_to_org_id = ship_su.site_use_id
            AND ship_su.cust_acct_site_id = ship_cas.cust_acct_site_id (+)
            AND ship_cas.party_site_id = ship_ps.party_site_id (+)
            AND ship_loc.location_id (+) = ship_ps.location_id
            AND msi.inventory_item_id = oel.inventory_item_id
            AND msi.organization_id = oel.ship_from_org_id
            AND msi.inventory_item_id = cic.inventory_item_id (+)
            AND msi.organization_id = cic.organization_id (+)
            AND oel.line_type_id = ot.transaction_type_id
            AND jow.invoice_number IS NOT NULL
            AND trunc(jow.transaction_date) BETWEEN trunc(TO_DATE(dp.p_start_date, 'YYYY-MM-DD HH24:MI:SS')) AND trunc(TO_DATE(dp.p_end_date, 'YYYY-MM-DD HH24:MI:SS'))
        UNION ALL
        SELECT
            dp.p_start_date                                         start_date,
            dp.p_end_date                                           end_date,
            msi.attribute24                                         hsn_code,
            msi.inventory_item_id,
            oeh.order_number,
            oeh.header_id,
            oel.line_id,
            TO_CHAR(oel.promise_date, 'dd-mon-yyyy')                promise_date,
            NULL                                                    excise_invoice_no,
            NULL                                                    excise_invoice_date,
            DECODE(msi.organization_id, 82, 'KHOPOLI', 84, 'PUNE')  "REGIONS",
            msi.segment1                                            ordered_item,
            msi.description,
            (
                SELECT
                    mc.concatenated_segments
                FROM
                    apps.mtl_categories_b_kfv mc,
                    apps.mtl_item_categories  i,
                    apps.mtl_category_sets_tl j
                WHERE
                        mc.category_id = i.category_id
                    AND i.inventory_item_id = msi.inventory_item_id
                    AND i.organization_id = msi.organization_id
                    AND i.category_set_id = j.category_set_id
                    AND j.category_set_name = 'XXHHL_RM_CATEGORIES'
                    AND ROWNUM = 1
            )                                                       subcategory,
            (
                SELECT
                    mc.concatenated_segments
                FROM
                    apps.mtl_categories_b_kfv mc,
                    apps.mtl_item_categories  i,
                    apps.mtl_category_sets_tl j
                WHERE
                        mc.category_id = i.category_id
                    AND i.inventory_item_id = msi.inventory_item_id
                    AND i.organization_id = msi.organization_id
                    AND i.category_set_id = j.category_set_id
                    AND j.category_set_name = 'XXHHL_ITEM_CATEGORY'
                    AND ROWNUM = 1
            )                                                       category,
            (
                CASE
                    WHEN ot.name = 'SP Line'       THEN 'SPR'
                    WHEN ot.name = 'Internal line' THEN 'INT'
                    ELSE SUBSTR(oel.ordered_item, 1, 3)
                END
            )                                                       short_code,
            ot.name,
            hp_ship.party_name                                      customer_name,
            hp_ship.party_name
            || ' '
            || bill_loc.address1
            || bill_loc.address2
            || bill_loc.address3
            || bill_loc.address4
            || ' '
            || bill_loc.city
            || ' '
            || bill_loc.state
            || ' '
            || bill_loc.postal_code                                 buyer,
            bill_loc.state                                          buyer_state,
            (
                CASE
                    WHEN su_ship.attribute5 = 'Y' THEN
                        hp_ship.party_name
                        || ' '
                        || ship_loc.address1
                        || ship_loc.address2
                        || ship_loc.address3
                        || ship_loc.address4
                        || ' '
                        || ship_loc.city
                        || ' '
                        || ship_loc.state
                        || ' '
                        || ship_loc.postal_code
                    WHEN su_ship.attribute5 IS NULL THEN
                        ship_loc.address1
                        || ship_loc.address2
                        || ship_loc.address3
                        || ship_loc.address4
                        || ' '
                        || ship_loc.city
                        || ' '
                        || ship_loc.state
                        || ' '
                        || ship_loc.postal_code
                END
            )                                                       consignee,
            hca_ship.attribute1                                     customer_type,
            hca_ship.account_number                                 account_number,
            raa_ship.attribute2                                     region,
            raa_ship.attribute3                                     buyer_sector,
            raa_ship.attribute4                                     buyer_segment,
            su_ship.attribute1                                      cons_region,
            su_ship.attribute2                                      cons_sector,
            su_ship.attribute3                                      cons_segment,
            rctla.quantity_credited                                 quantity,
            msi.primary_unit_of_measure                             uom,
            rctla.unit_selling_price                                unit_selling_price,
            oel.unit_list_price,
            ( rctla.quantity_credited * (
                SELECT
                    SUM(NVL(a.adjusted_amount, 0))
                FROM
                    apps.oe_price_adjustments_v a,
                    apps.qp_list_lines          b
                WHERE
                        a.header_id = oeh.header_id
                    AND a.line_id = oel.line_id
                    AND a.adjustment_type_code = 'SUR'
                    AND a.applied_flag = 'Y'
                    AND b.list_header_id = a.list_header_id
                    AND b.list_line_id = a.list_line_id
                    AND b.attribute1 = 'Packing and Forwarding'
            ) )                                                     packing_and_forwarding,
            ( rctla.quantity_credited * (
                SELECT
                    SUM(NVL(a.adjusted_amount, 0))
                FROM
                    apps.oe_price_adjustments_v a,
                    apps.qp_list_lines          b
                WHERE
                        a.header_id = oeh.header_id
                    AND a.line_id = oel.line_id
                    AND a.adjustment_type_code = 'SUR'
                    AND a.applied_flag = 'Y'
                    AND b.list_header_id = a.list_header_id
                    AND b.list_line_id = a.list_line_id
                    AND b.attribute1 = 'Inspection Charges'
            ) )                                                     inspection_charges,
            ( rctla.quantity_credited * (
                SELECT
                    SUM(NVL(a.adjusted_amount, 0))
                FROM
                    apps.oe_price_adjustments_v a,
                    apps.qp_list_lines          b
                WHERE
                        a.header_id = oeh.header_id
                    AND a.line_id = oel.line_id
                    AND a.adjustment_type_code = 'SUR'
                    AND a.applied_flag = 'Y'
                    AND b.list_header_id = a.list_header_id
                    AND b.list_line_id = a.list_line_id
                    AND b.attribute1 = 'Order Processing Charges'
            ) )                                                     order_processing_charges,
            ( rctla.quantity_credited * (
                SELECT
                    SUM(NVL(a.adjusted_amount, 0))
                FROM
                    apps.oe_price_adjustments_v a,
                    apps.qp_list_lines          b
                WHERE
                        a.header_id = oeh.header_id
                    AND a.line_id = oel.line_id
                    AND a.adjustment_type_code = 'SUR'
                    AND a.applied_flag = 'Y'
                    AND b.list_header_id = a.list_header_id
                    AND b.list_line_id = a.list_line_id
                    AND b.attribute1 IS NULL
            ) )                                                     other_sur_charge,
            ( rctla.quantity_credited * (
                SELECT
                    SUM(adjusted_amount)
                FROM
                    apps.oe_price_adjustments_v
                WHERE
                        header_id = oeh.header_id
                    AND line_id = oel.line_id
                    AND adjustment_type_code = 'DIS'
                    AND applied_flag = 'Y'
            ) )                                                     "DISCOUNT",
            ( rctla.quantity_credited * (
                SELECT
                    SUM(adjusted_amount)
                FROM
                    apps.oe_price_adjustments_v
                WHERE
                        header_id = oeh.header_id
                    AND line_id = oel.line_id
                    AND adjustment_type_code NOT IN ( 'DIS', 'SUR' )
            ) )                                                     other,
            rcta.trx_number                                         "TRX_NUMBER",
            NULL                                                    "ITEM_COST",
            NULL                                                    "CURRENT_ITEM_COST",
            ( rctla.quantity_credited * rctla.unit_selling_price )  assessable_value,
            (
                SELECT
                    SUM(jaio.tax_amount)
                FROM
                    apps.jai_om_oe_rma_taxes jaio,
                    apps.jai_cmn_taxes_all   jait,
                    apps.jai_om_oe_rma_lines jrl
                WHERE
                        jait.tax_id = jaio.tax_id
                    AND jrl.rma_line_id = jaio.rma_line_id
                    AND jrl.rma_line_id = oel.line_id
                    AND jait.tax_type = 'CST'
            ) * - 1                                                 "CST",
            (
                SELECT
                    SUM(jaio.tax_amount)
                FROM
                    apps.jai_om_oe_rma_taxes jaio,
                    apps.jai_cmn_taxes_all   jait,
                    apps.jai_om_oe_rma_lines jrl
                WHERE
                        jait.tax_id = jaio.tax_id
                    AND jrl.rma_line_id = jaio.rma_line_id
                    AND jrl.rma_line_id = oel.line_id
                    AND jait.tax_type = 'Excise'
            ) * - 1                                                 "EXCISE",
            (
                SELECT
                    SUM(jaio.tax_amount)
                FROM
                    apps.jai_om_oe_rma_taxes jaio,
                    apps.jai_cmn_taxes_all   jait,
                    apps.jai_om_oe_rma_lines jrl
                WHERE
                        jait.tax_id = jaio.tax_id
                    AND jrl.rma_line_id = jaio.rma_line_id
                    AND jrl.rma_line_id = oel.line_id
                    AND jait.tax_type = 'VALUE ADDED TAX'
            ) * - 1                                                 "VAT",
            (
                SELECT
                    SUM(jaio.tax_amount)
                FROM
                    apps.jai_om_oe_rma_taxes jaio,
                    apps.jai_cmn_taxes_all   jait,
                    apps.jai_om_oe_rma_lines jrl
                WHERE
                        jait.tax_id = jaio.tax_id
                    AND jrl.rma_line_id = jaio.rma_line_id
                    AND jrl.rma_line_id = oel.line_id
                    AND jait.tax_type NOT IN ( 'CST', 'Excise', 'VALUE ADDED TAX' )
            ) * - 1                                                 "TOTAL",
            (
                SELECT DISTINCT
                    jtl.tax_rate_code
                FROM
                    apps.jai_tax_lines jtl
                WHERE
                        jtl.tax_rate_code LIKE 'IGST%'
                    AND jtl.trx_line_id = oel.line_id
                    AND ROWNUM = 1
            )                                                       "IGST_NAME",
            (
                SELECT DISTINCT
                    jtl.rounded_tax_amt_fun_curr
                FROM
                    apps.jai_tax_lines jtl
                WHERE
                        jtl.tax_rate_code LIKE 'IGST%'
                    AND jtl.trx_line_id = oel.line_id
                    AND ROWNUM = 1
            ) * - 1                                                 "IGST_AMT",
            (
                SELECT DISTINCT
                    jtl.tax_rate_code
                FROM
                    apps.jai_tax_lines jtl
                WHERE
                        jtl.tax_rate_code LIKE 'CGST%'
                    AND jtl.trx_line_id = oel.line_id
                    AND ROWNUM = 1
            )                                                       "CGST_NAME",
            (
                SELECT DISTINCT
                    jtl.rounded_tax_amt_fun_curr
                FROM
                    apps.jai_tax_lines jtl
                WHERE
                        jtl.tax_rate_code LIKE 'CGST%'
                    AND jtl.trx_line_id = oel.line_id
                    AND ROWNUM = 1
            ) * - 1                                                 "CGST_AMT",
            (
                SELECT DISTINCT
                    jtl.tax_rate_code
                FROM
                    apps.jai_tax_lines jtl
                WHERE
                        jtl.tax_rate_code LIKE 'SGST%'
                    AND jtl.trx_line_id = oel.line_id
                    AND ROWNUM = 1
            )                                                       "SGST_NAME",
            (
                SELECT DISTINCT
                    jtl.rounded_tax_amt_fun_curr
                FROM
                    apps.jai_tax_lines jtl
                WHERE
                        jtl.tax_rate_code LIKE 'SGST%'
                    AND jtl.trx_line_id = oel.line_id
                    AND ROWNUM = 1
            ) * - 1                                                 "SGST_AMT",
            (
                SELECT DISTINCT
                    jtl.tax_rate_code
                FROM
                    apps.jai_tax_lines jtl
                WHERE
                        jtl.tax_rate_code LIKE 'TCS%'
                    AND jtl.trx_line_id = oel.line_id
                    AND ROWNUM = 1
            )                                                       "TCS_NAME",
            (
                SELECT DISTINCT
                    jtl.rounded_tax_amt_fun_curr
                FROM
                    apps.jai_tax_lines jtl
                WHERE
                        jtl.tax_rate_code LIKE 'TCS%'
                    AND jtl.trx_line_id = oel.line_id
                    AND ROWNUM = 1
            ) * - 1                                                 "TCS_AMT",
            (
                SELECT
                    NVL(jca.tan_no, ' ')
                FROM
                    apps.jai_cmn_cus_addresses jca
                WHERE
                        jca.customer_id = hca_bill.cust_account_id
                    AND jca.address_id = su_ship.cust_acct_site_id
                    AND ROWNUM = 1
            )                                                       tan_no,
            (
                SELECT
                    NVL(jca.st_reg_no, ' ')
                FROM
                    apps.jai_cmn_cus_addresses jca
                WHERE
                        jca.customer_id = hca_bill.cust_account_id
                    AND jca.address_id = su_ship.cust_acct_site_id
                    AND ROWNUM = 1
            )                                                       st_reg_no,
            (
                SELECT
                    NVL(jca.cst_reg_no, ' ')
                FROM
                    apps.jai_cmn_cus_addresses jca
                WHERE
                        jca.customer_id = hca_bill.cust_account_id
                    AND jca.address_id = su_ship.cust_acct_site_id
                    AND ROWNUM = 1
            )                                                       cst_reg_no,
            (
                SELECT
                    NVL(jca.vat_reg_no, ' ')
                FROM
                    apps.jai_cmn_cus_addresses jca
                WHERE
                        jca.customer_id = hca_bill.cust_account_id
                    AND jca.address_id = su_ship.cust_acct_site_id
                    AND ROWNUM = 1
            )                                                       vat_reg_no,
            su_ship.attribute6                                      con_gst,
            su_bill.attribute6                                      buyer_gst,
            ship_loc.state                                          cons_state
        FROM
            apps.ra_customer_trx_all          rcta,
            apps.ra_cust_trx_line_gl_dist_all rctlgd,
            apps.ra_cust_trx_types_all        rctt,
            apps.hz_cust_accounts             hca_ship,
            apps.hz_parties                   hp_ship,
            apps.hz_cust_acct_sites_all       raa_ship,
            apps.hz_party_sites               raa_ship_ps,
            apps.hz_locations                 ship_loc,
            apps.hz_cust_site_uses_all        su_ship,
            apps.hz_cust_accounts             hca_bill,
            apps.hz_parties                   hp_bill,
            apps.hz_cust_acct_sites_all       raa_bill,
            apps.hz_party_sites               raa_bill_ps,
            apps.hz_locations                 bill_loc,
            apps.hz_cust_site_uses_all        su_bill,
            apps.ra_customer_trx_lines_all    rctla,
            apps.oe_order_headers_all         oeh,
            apps.oe_order_lines_all           oel,
            apps.jai_cmn_cus_addresses        jca1,
            apps.jai_cmn_cus_addresses        jca,
            apps.mtl_system_items_b           msi,
            apps.oe_transaction_types_tl      ot,
            date_params                       dp
        WHERE
                1 = 1
            AND rctla.customer_trx_id = rcta.customer_trx_id
            AND rctlgd.customer_trx_id = rcta.customer_trx_id
            AND 'REC' = rctlgd.account_class
            AND 'Y' = rctlgd.latest_rec_flag
            AND rcta.cust_trx_type_id = rctt.cust_trx_type_id
            AND rctt.type <> 'BR'
            AND rctt.org_id = rcta.org_id
            AND rcta.ship_to_customer_id = hca_ship.cust_account_id (+)
            AND hca_ship.party_id = hp_ship.party_id (+)
            AND rcta.ship_to_site_use_id = su_ship.site_use_id
            AND su_ship.cust_acct_site_id = raa_ship.cust_acct_site_id (+)
            AND raa_ship.party_site_id = raa_ship_ps.party_site_id (+)
            AND ship_loc.location_id (+) = raa_ship_ps.location_id
            AND rcta.bill_to_customer_id = hca_bill.cust_account_id (+)
            AND hca_bill.party_id = hp_bill.party_id (+)
            AND rcta.bill_to_site_use_id = su_bill.site_use_id
            AND su_bill.cust_acct_site_id = raa_bill.cust_acct_site_id (+)
            AND raa_bill.party_site_id = raa_bill_ps.party_site_id (+)
            AND bill_loc.location_id (+) = raa_bill_ps.location_id
            AND rctla.interface_line_attribute6 = TO_CHAR(oel.line_id)
            AND rctla.interface_line_attribute1 = TO_CHAR(oeh.order_number)
            AND jca.customer_id (+) = hca_ship.cust_account_id
            AND jca.address_id (+) = su_ship.cust_acct_site_id
            AND jca1.customer_id (+) = hca_bill.cust_account_id
            AND jca1.address_id (+) = su_bill.cust_acct_site_id
            AND rctla.inventory_item_id = msi.inventory_item_id
            AND oel.ship_from_org_id = msi.organization_id
            AND rcta.org_id = oeh.org_id
            AND oeh.header_id = oel.header_id
            AND oeh.org_id = 81
            AND oel.line_type_id = ot.transaction_type_id
            AND ot.transaction_type_id IN ( 1052 )
            AND TRUNC(oel.actual_shipment_date) BETWEEN TRUNC(TO_DATE(dp.p_start_date, 'YYYY-MM-DD HH24:MI:SS'))
                                                    AND TRUNC(TO_DATE(dp.p_end_date, 'YYYY-MM-DD HH24:MI:SS'))
    ) x
ORDER BY
    excise_invoice_no

