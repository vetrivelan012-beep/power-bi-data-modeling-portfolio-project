// ============================================================
// Query:   fact_order_process
// Type:    Fact table
// Source:  reference to orders
// Grain:   one row per order
// Steps:   keep needed columns, look up customer_id, add ship,
//          delivery, invoice and pay dates, rename, reorder
// ============================================================

let
    Source = orders,
    #"Removed Other Columns" = Table.SelectColumns(Source,{"CustomerName", "OrderID", "OrderDate"}),
    #"Merged Queries" = Table.NestedJoin(#"Removed Other Columns", {"CustomerName"}, dim_customer, {"customer_name"}, "dim_customer", JoinKind.LeftOuter),
    #"Expanded dim_customer" = Table.ExpandTableColumn(#"Merged Queries", "dim_customer", {"customer_id"}, {"dim_customer.customer_id"}),
    #"Reordered Columns" = Table.ReorderColumns(#"Expanded dim_customer",{"dim_customer.customer_id", "OrderID", "CustomerName", "OrderDate"}),
    #"Merged Queries1" = Table.NestedJoin(#"Reordered Columns", {"OrderID"}, shipments, {"OrderID"}, "shipments", JoinKind.LeftOuter),
    #"Expanded shipments" = Table.ExpandTableColumn(#"Merged Queries1", "shipments", {"ShipDate", "DeliveryDate"}, {"shipments.ShipDate", "shipments.DeliveryDate"}),
    #"Merged Queries2" = Table.NestedJoin(#"Expanded shipments", {"OrderID"}, INVOICES, {"OrderID"}, "INVOICES", JoinKind.LeftOuter),
    #"Expanded INVOICES" = Table.ExpandTableColumn(#"Merged Queries2", "INVOICES", {"InvoiceID", "InvoiceDate"}, {"INVOICES.InvoiceID", "INVOICES.InvoiceDate"}),
    #"Merged Queries3" = Table.NestedJoin(#"Expanded INVOICES", {"INVOICES.InvoiceID"}, payments, {"InvoiceID"}, "payments", JoinKind.LeftOuter),
    #"Expanded payments" = Table.ExpandTableColumn(#"Merged Queries3", "payments", {"PayDate"}, {"payments.PayDate"}),
    #"Reordered Columns1" = Table.ReorderColumns(#"Expanded payments",{"dim_customer.customer_id", "OrderID", "INVOICES.InvoiceID", "CustomerName", "OrderDate", "shipments.ShipDate", "shipments.DeliveryDate", "INVOICES.InvoiceDate", "payments.PayDate"}),
    #"Renamed Columns" = Table.RenameColumns(#"Reordered Columns1",{{"dim_customer.customer_id", "customer_id"}, {"OrderID", "order_id"}, {"INVOICES.InvoiceID", "invoice_id"}, {"CustomerName", "customer_name"}, {"OrderDate", "order_date"}, {"shipments.ShipDate", "ship_date"}, {"shipments.DeliveryDate", "delivery_date"}, {"INVOICES.InvoiceDate", "invoice_date"}, {"payments.PayDate", "pay_date"}}),
    #"Removed Columns" = Table.RemoveColumns(#"Renamed Columns",{"invoice_id", "customer_name"}),
    #"Reordered Columns2" = Table.ReorderColumns(#"Removed Columns",{"order_id", "customer_id", "order_date", "ship_date", "delivery_date", "invoice_date", "pay_date"})
in
    #"Reordered Columns2"
