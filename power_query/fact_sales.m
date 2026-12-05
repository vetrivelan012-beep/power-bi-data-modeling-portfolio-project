// ============================================================
// Query:   fact_sales
// Type:    Fact table
// Source:  reference to order_line_items (raw order lines)
// Grain:   one row per order line
// Steps:   merge orders, then look up customer, product,
//          order flag and geo keys, remove text columns,
//          rename to snake_case, set order_date type
// ============================================================

let
    Source = order_line_items,
    #"Merged Queries" = Table.NestedJoin(Source, {"OrderID"}, orders, {"OrderID"}, "orders", JoinKind.LeftOuter),
    #"Expanded orders" = Table.ExpandTableColumn(#"Merged Queries", "orders", {"CustomerName", "CustomerCity", "RegionName", "ShipToCity", "BillToCity", "OrderDate", "OrderChannel", "Status", "Priority", "OrderTotal"}, {"orders.CustomerName", "orders.CustomerCity", "orders.RegionName", "orders.ShipToCity", "orders.BillToCity", "orders.OrderDate", "orders.OrderChannel", "orders.Status", "orders.Priority", "orders.OrderTotal"}),
    #"Merged Queries1" = Table.NestedJoin(#"Expanded orders", {"orders.CustomerName"}, dim_customer, {"customer_name"}, "dim_customer", JoinKind.LeftOuter),
    #"Expanded dim_customer" = Table.ExpandTableColumn(#"Merged Queries1", "dim_customer", {"customer_id"}, {"dim_customer.customer_id"}),
    #"Merged Queries2" = Table.NestedJoin(#"Expanded dim_customer", {"ProductName"}, dim_product, {"product_name"}, "dim_product", JoinKind.LeftOuter),
    #"Expanded dim_product" = Table.ExpandTableColumn(#"Merged Queries2", "dim_product", {"product_key"}, {"dim_product.product_key"}),
    #"Merged Queries3" = Table.NestedJoin(#"Expanded dim_product", {"orders.OrderChannel", "orders.Status", "orders.Priority"}, dim_order_flags, {"order_channel", "status", "priority"}, "dim_order_flags", JoinKind.LeftOuter),
    #"Expanded dim_order_flags" = Table.ExpandTableColumn(#"Merged Queries3", "dim_order_flags", {"flag_key"}, {"dim_order_flags.flag_key"}),
    #"Removed Columns" = Table.RemoveColumns(#"Expanded dim_order_flags",{"ProductName", "orders.CustomerCity", "orders.RegionName", "orders.OrderChannel", "orders.Status", "orders.Priority", "orders.OrderTotal"}),
    #"Reordered Columns" = Table.ReorderColumns(#"Removed Columns",{"LineID", "OrderID", "dim_product.product_key", "dim_customer.customer_id", "dim_order_flags.flag_key", "orders.ShipToCity", "orders.BillToCity", "orders.OrderDate", "Quantity", "UnitPrice", "UnitCost", "DiscountPct", "LineTotal", "orders.CustomerName"}),
    #"Merged Queries4" = Table.NestedJoin(#"Reordered Columns", {"orders.ShipToCity"}, dim_geo, {"city_name"}, "dim_geo", JoinKind.LeftOuter),
    #"Merged Queries5" = Table.NestedJoin(#"Merged Queries4", {"orders.BillToCity"}, dim_geo, {"city_name"}, "dim_geo.1", JoinKind.LeftOuter),
    #"Expanded dim_geo" = Table.ExpandTableColumn(#"Merged Queries5", "dim_geo", {"geo_key"}, {"dim_geo.geo_key"}),
    #"Renamed Columns" = Table.RenameColumns(#"Expanded dim_geo",{{"dim_geo.geo_key", "ship_to_city"}}),
    #"Expanded dim_geo.1" = Table.ExpandTableColumn(#"Renamed Columns", "dim_geo.1", {"geo_key"}, {"dim_geo.1.geo_key"}),
    #"Renamed Columns1" = Table.RenameColumns(#"Expanded dim_geo.1",{{"dim_geo.1.geo_key", "bill_to_city"}}),
    #"Reordered Columns1" = Table.ReorderColumns(#"Renamed Columns1",{"LineID", "OrderID", "dim_product.product_key", "dim_customer.customer_id", "dim_order_flags.flag_key", "ship_to_city", "bill_to_city", "orders.ShipToCity", "orders.BillToCity", "orders.OrderDate", "Quantity", "UnitPrice", "UnitCost", "DiscountPct", "LineTotal", "orders.CustomerName"}),
    #"Removed Columns1" = Table.RemoveColumns(#"Reordered Columns1",{"orders.ShipToCity", "orders.BillToCity", "orders.CustomerName"}),
    #"Renamed Columns2" = Table.RenameColumns(#"Removed Columns1",{{"LineID", "line_id"}, {"OrderID", "order_id"}, {"dim_product.product_key", "product_key"}, {"dim_customer.customer_id", "customer_id"}, {"dim_order_flags.flag_key", "flag_key"}, {"ship_to_city", "ship_to_city_key"}, {"bill_to_city", "bill_to_city_key"}, {"orders.OrderDate", "order_date"}, {"Quantity", "quantity"}, {"UnitPrice", "unit_price"}, {"UnitCost", "unit_cost"}, {"DiscountPct", "discount"}, {"LineTotal", "line_total"}}),
    #"Changed Type" = Table.TransformColumnTypes(#"Renamed Columns2",{{"order_date", type date}})
in
    #"Changed Type"
