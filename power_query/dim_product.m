// ============================================================
// Query:   dim_product
// Type:    Dimension table
// Source:  reference to products (raw product table)
// Grain:   one row per product
// Steps:   filter rows, merge subcategories, proper case,
//          add product_key, remove technical columns,
//          rename to snake_case, filter invalid products
// ============================================================

let
    Source = products,
    #"Filtered Rows" = Table.SelectRows(Source, each ([ProductCode] <> "ZZZ-000")),
    #"Merged Queries" = Table.NestedJoin(#"Filtered Rows", {"SubcategoryName"}, subcategories, {"CategorySubcategory.2"}, "subcategories", JoinKind.LeftOuter),
    #"Expanded subcategories" = Table.ExpandTableColumn(#"Merged Queries", "subcategories", {"CategorySubcategory.1", "CategorySubcategory.2"}, {"subcategories.CategorySubcategory.1", "subcategories.CategorySubcategory.2"}),
    #"Reordered Columns" = Table.ReorderColumns(#"Expanded subcategories",{"ProductCode", "ProductName", "Brand", "subcategories.CategorySubcategory.1", "SubcategoryName", "UnitPrice", "PrimarySupplier", "ProductDescription", "hash_key", "source_id", "subcategories.CategorySubcategory.2"}),
    #"Capitalized Each Word" = Table.TransformColumns(#"Reordered Columns",{{"subcategories.CategorySubcategory.1", Text.Proper, type text}}),
    #"Removed Columns" = Table.RemoveColumns(#"Capitalized Each Word",{"subcategories.CategorySubcategory.2"}),
    #"Reordered Columns1" = Table.ReorderColumns(#"Removed Columns",{"ProductCode", "ProductName", "Brand", "SubcategoryName", "subcategories.CategorySubcategory.1", "UnitPrice", "PrimarySupplier", "ProductDescription", "hash_key", "source_id"}),
    #"Added Index" = Table.AddIndexColumn(#"Reordered Columns1", "Index", 1, 1, Int64.Type),
    #"Renamed Columns" = Table.RenameColumns(#"Added Index",{{"Index", "product_key"}}),
    #"Reordered Columns2" = Table.ReorderColumns(#"Renamed Columns",{"product_key", "ProductCode", "ProductName", "Brand", "SubcategoryName", "subcategories.CategorySubcategory.1", "UnitPrice", "PrimarySupplier", "ProductDescription", "hash_key", "source_id"}),
    #"Removed Columns1" = Table.RemoveColumns(#"Reordered Columns2",{"ProductDescription", "hash_key", "source_id"}),
    #"Renamed Columns1" = Table.RenameColumns(#"Removed Columns1",{{"ProductCode", "product_code"}, {"ProductName", "product_name"}, {"Brand", "brand"}, {"SubcategoryName", "subcategory"}, {"subcategories.CategorySubcategory.1", "category"}, {"UnitPrice", "price"}, {"PrimarySupplier", "primary_supplier"}}),
    #"Filtered Rows1" = Table.SelectRows(#"Renamed Columns1", each ([product_code] <> "ELE-901" and [product_code] <> "HOM-902"))
in
    #"Filtered Rows1"
