table 50100 "EBT Work Header"
{
    Caption = 'Work Header';
    DataClassification = CustomerContent;
    LookupPageId = "EBT Work Orders";
    DrillDownPageId = "EBT Work Orders";

    fields
    {
        field(1; "No."; Code[20])
        {
            Caption = 'No.';
            trigger OnValidate()
            begin
                if "No." <> xRec."No." then begin
                    GetInventorySetup();
                    NoSeries.TestManual(InventorySetup."EBT Work Order Nos.");
                end;
            end;
        }
        field(2; "Item No."; Code[20])
        {
            Caption = 'Item No.';
            TableRelation = Item."No." where(Type = const(Inventory));

            trigger OnValidate()
            var

                ItemRec: Record Item;
            begin
                Clear(Description);
                Clear("Unit Of Measure Code");
                Clear(Quantity);
                Clear("Posting Date");
                Clear("Location Code");
                Clear("Bin Code");
                if ItemRec.Get("Item No.") then begin
                    Description := ItemRec.Description;
                    Validate("Unit Of Measure Code", ItemRec."Base Unit of Measure");
                    "Unit Cost" := GetUnitCost();
                    "Posting Date" := Today;
                end;

                if "Item No." <> xRec."Item No." then begin
                    WorkLineMgmt.DeleteWorkLine(Rec);

                end;

            end;
        }
        field(3; "Location Code"; Code[10])
        {
            Caption = 'Location Code';
            TableRelation = Location.Code;

            trigger OnValidate()
            var
                LocationRec: Record Location;
            begin
                if LocationRec.Get("Location Code") then;

                Validate("Unit Cost", GetUnitCost());
            end;
        }
        field(4; "Bin Code"; Code[20])
        {
            Caption = 'Bin Code';
            TableRelation = Bin.Code where("Location Code" = field("Location Code"));

            trigger OnLookup()
            var
                WmsManagement: Codeunit "WMS Management";
                BinCode: code[20];
            begin
                BinCode := WmsManagement.BinLookUp("Location Code", "Item No.", "Variant Code", '');

                if BinCode <> '' then
                    Validate("Bin Code", BinCode);
            end;

            trigger OnValidate()
            begin
                //CheckBOMItem();
                ValidateBinCode("Bin Code");
            end;
        }
        field(7; "Unit Of Measure Code"; Code[10])
        {
            Caption = 'Unit Of Measure';
            TableRelation = "Item Unit of Measure".Code where("Item No." = field("Item No."));
            trigger OnValidate()
            var
                UOMMgt: Codeunit "Unit of Measure Management";
            begin
                GetItem();
                "Qty. Rounding Precision" := UOMMgt.GetQtyRoundingPrecision(Item, "Unit of Measure Code");
                "Unit Cost" := GetUnitCost();
                Validate(Quantity);
            end;
        }
        field(8; "Posting Date"; Date)
        {
            Caption = 'Posting Date ';
        }
        field(12; Description; Text[100])
        {
            DataClassification = ToBeClassified;
        }


        field(14; "Variant Code"; Code[10])
        {
            Caption = 'Variant Code';
            TableRelation = "Item Variant".Code where("Item No." = field("Item No."),
                                                       Code = field("Variant Code"));

            trigger OnValidate()
            var
                ItemVariant: Record "Item Variant";
            begin
                if Rec."Variant Code" = '' then
                    SetDescriptionsFromItem()
                else begin
                    ItemVariant.SetLoadFields(Description, "Description 2", Blocked);
                    ItemVariant.Get("Item No.", "Variant Code");
                    ItemVariant.TestField(Blocked, false);
                    Description := ItemVariant.Description;
                end;

                Validate("Unit Cost", GetUnitCost());
                GetDefaultBin();
            end;
        }
        field(17; "Qty. Rounding Precision"; Decimal)
        {
            Caption = 'Qty. Rounding Precision';
            InitValue = 0;
            DecimalPlaces = 0 : 5;
            MinValue = 0;
            MaxValue = 1;
            Editable = false;
        }

        field(18; Quantity; Decimal)
        {
            Caption = 'Quantity';
            DecimalPlaces = 0 : 5;
            MinValue = 0;
            FieldClass = FlowField;
            CalcFormula = sum("EBT Work Lines".Quantity where("Document No." = field("No.")));
            Editable = false;
        }
        field(19; "Unit Cost"; Decimal)
        {
            DataClassification = CustomerContent;
            Editable = false;

            trigger OnValidate()
            var
                SkuItemUnitCost: Decimal;
            begin
                if "Item No." <> '' then begin
                    GetItem();

                    if Item."Costing Method" = Item."Costing Method"::Standard then begin
                        SkuItemUnitCost := GetUnitCost();
                        if "Unit Cost" <> SkuItemUnitCost then
                            Error(Text005Lbl,
                              FieldCaption("Unit Cost"),
                              Item.FieldCaption("Costing Method"));
                    end;
                end;
            end;
        }

        field(21; "Shortcut Dimension 1 Code"; Code[20])
        {
            CaptionClass = '1,2,1';
            Caption = 'Shortcut Dimension 1 Code';
            TableRelation = "Dimension Value".Code where("Global Dimension No." = const(1),
                                                          Blocked = const(false));

            trigger OnValidate()
            begin
                Rec.ValidateShortcutDimCode(1, "Shortcut Dimension 1 Code");
            end;
        }
        field(22; "Shortcut Dimension 2 Code"; Code[20])
        {
            CaptionClass = '1,2,2';
            Caption = 'Shortcut Dimension 2 Code';
            TableRelation = "Dimension Value".Code where("Global Dimension No." = const(2),
                                                          Blocked = const(false));

            trigger OnValidate()
            begin
                Rec.ValidateShortcutDimCode(2, "Shortcut Dimension 2 Code");
            end;
        }
        field(480; "Dimension Set ID"; Integer)
        {
            Caption = 'Dimension Set ID';
            Editable = false;
            TableRelation = "Dimension Set Entry";

            trigger OnLookup()
            begin
                Rec.ShowDimensions();
            end;

            trigger OnValidate()
            var
                DimMgt: Codeunit DimensionManagement;
            begin
                SetCurrentFieldNum(FieldNo("Dimension Set ID"));
                ClearCurrentFieldNum(FieldNo("Dimension Set ID"));
                DimMgt.UpdateGlobalDimFromDimSetID("Dimension Set ID", "Shortcut Dimension 1 Code", "Shortcut Dimension 2 Code");
            end;
        }
        field(20; "No. Series"; Code[20])
        {
            DataClassification = ToBeClassified;
            TableRelation = "No. Series";
        }
    }
    keys
    {
        key(PK; "No.")
        {
            Clustered = true;
        }
    }

    trigger OnInsert()
    var
    begin
        InitInsert();
    end;

    trigger OnDelete()
    var
    begin
        DeleteWorkLines();
    end;

    procedure DeleteWorkLines()
    var
        WorkLine: Record "EBT Work Lines";
        ReservMgt: Codeunit "Reservation Management";
    begin
        WorkLine.SetRange("Document No.", "No.");
        if WorkLine.Find('-') then begin
            ReservMgt.DeleteDocumentReservation(
                DATABASE::"EBT Work Lines", 1, "No.", true);
            repeat
                WorkLine.Delete(true);
            until WorkLine.Next() = 0;
        end;
    end;

    local procedure SetDescriptionsFromItem()
    begin
        GetItem();
        Description := Item.Description;
    end;

    local procedure GetItem()
    begin
        TestField("Item No.");
        if Item."No." <> "Item No." then
            Item.Get("Item No.");
    end;

    procedure InitInsert()
    begin
        if "No." = '' then begin
            GetInventorySetup();
            "No. Series" := InventorySetup."EBT Work Order Nos.";
            // if NoSeries.AreRelated(InventorySetup."EBT Work Order Nos.", xRec."No. Series") then
            //"No. Series" := xRec."No. Series";

            "No." := NoSeries.GetNextNo("No. Series", Today, true);

        end;
    end;


    local procedure GetInventorySetup()
    begin
        InventorySetup.Get();
        InventorySetup.TestField("EBT Work Order Nos.");
        InventorySetup.TestField("EBT Pstd Work Order Nos.");
    end;

    procedure SendToPosting(PostingCodeunitID: Integer) IsSuccess: Boolean
    var
        ErrorContextElement: Codeunit "Error Context Element";
        ErrorMessageMgt: Codeunit "Error Message Management";
        ErrorMessageHandler: Codeunit "Error Message Handler";
    begin
        Commit();
        ErrorMessageMgt.Activate(ErrorMessageHandler);
        ErrorMessageMgt.PushContext(ErrorContextElement, RecordId, 0, '');
        IsSuccess := CODEUNIT.Run(PostingCodeunitID, Rec);
        if not IsSuccess then
            ErrorMessageHandler.ShowErrors();
    end;

    procedure CheckItemAvailability()
    var
        GrossRequirement: Decimal;
        PlannedOrderRcpt: Decimal;
        ScheduledRcpt: Decimal;
        PlannedOrderReleases: Decimal;
        ProjAvailableBalance: Decimal;
        ExpectedInventory: Decimal;
        AvailableInventory: Decimal;
        AmountType: Enum "Analysis Amount Type";
        DummyQtyAvailable: Decimal;
        ItemRec: Record Item;
        ItemAvailFormsMgt: Codeunit "Item Availability Forms Mgt";
        AvailabilityWarningLbl: label 'The quantity on inventory is not sufficient to cover the net change in inventory. Are you sure that you want to record the quantity?';
    begin
        Clear(ProjAvailableBalance);
        ItemRec.Reset();
        ItemRec.SetRange("No.", "Item No.");
        ItemRec.SetRange("Location Filter", "Location Code");
        ItemRec.SetRange("Date Filter", 0D, WorkDate());
        if ItemRec.FindFirst() then
            ItemAvailFormsMgt.CalcAvailQuantities(
                                         ItemRec, AmountType = AmountType::"Net Change",
                                         GrossRequirement, PlannedOrderRcpt, ScheduledRcpt,
                                         PlannedOrderReleases, ProjAvailableBalance, ExpectedInventory, DummyQtyAvailable, AvailableInventory);

        if ExpectedInventory < Quantity then
            if not Confirm(AvailabilityWarningLbl, false) then
                Error('');
    end;

    procedure ItemExists(ItemNo: Code[20]): Boolean
    var
        Item2: Record Item;
    begin
        if not Item2.Get(ItemNo) then
            exit(false);
        exit(true);
    end;

    procedure AssistEdit(OldWorkHeader: Record "EBT Work Header") Result: Boolean
    var
        WorkHeader: Record "EBT Work Header";
    begin
        WorkHeader := Rec;
        GetInventorySetup();
        //if NoSeries.LookupRelatedNoSeries(InventorySetup."EBT Work Order Nos.", OldWorkHeader."No. Series", WorkHeader."No. Series") then begin
        WorkHeader."No." := NoSeries.GetNextNo(WorkHeader."No. Series", Today, true);
        Rec := WorkHeader;
        exit(true);
        // end;
    end;

    procedure GetDefaultBin()
    var
        Location: Record Location;
        WMSManagement: Codeunit "WMS Management";
    begin
        if (Quantity * xRec.Quantity > 0) and
           ("Item No." = xRec."Item No.") and
           ("Location Code" = xRec."Location Code") and
           ("Variant Code" = xRec."Variant Code")
        then
            exit;

        "Bin Code" := '';
        if ("Location Code" <> '') and ("Item No." <> '') then begin
            if Location."Bin Mandatory" and not Location."Directed Put-away and Pick" then
                WMSManagement.GetDefaultBin("Item No.", "Variant Code", "Location Code", "Bin Code");
        end;
    end;

    procedure ValidateBinCode(NewBinCode: Code[20])
    var
        WMSManagement: Codeunit "WMS Management";
        WhseIntegrationMgt: Codeunit "Whse. Integration Management";
    begin
        "Bin Code" := NewBinCode;

        if "Bin Code" <> '' then begin
            if Quantity < 0 then
                WMSManagement.FindBinContent("Location Code", "Bin Code", "Item No.", "Variant Code", '')
            else
                WMSManagement.FindBin("Location Code", "Bin Code", '');
            WhseIntegrationMgt.CheckBinTypeCode(DATABASE::"EBT Work Header",
              FieldCaption("Bin Code"),
              "Location Code",
              "Bin Code", 0);
            CheckBin();
        end;
    end;

    local procedure CheckBin()
    var
        BinContent: Record "Bin Content";
        Bin: Record Bin;
        Location: Record Location;
    begin
        if "Bin Code" <> '' then begin
            GetLocation(Location, "Location Code");
            if not Location."Check Whse. Class" then
                exit;

            if BinContent.Get(
                 "Location Code", "Bin Code",
                 "Item No.", "Variant Code", "Unit of Measure Code")
            then
                BinContent.CheckWhseClass(false)
            else begin
                Bin.Get("Location Code", "Bin Code");
                Bin.CheckWhseClass("Item No.", false);
            end;
        end;
    end;

    local procedure GetLocation(var Location: Record Location; LocationCode: Code[10])
    begin
        if LocationCode = '' then
            Clear(Location)
        else
            if Location.Code <> LocationCode then
                Location.Get(LocationCode);
    end;

    procedure GetUnitCost(): Decimal
    var
        StockkeepingUnit: Record "Stockkeeping Unit";
        UnitCost: Decimal;
    begin
        GetItem();
        StockkeepingUnit := Item.GetSKU("Location Code", "Variant Code");
        UnitCost := StockkeepingUnit."Unit Cost";
        exit(RoundUnitAmount(UnitCost));
    end;

    local procedure RoundUnitAmount(UnitAmount: Decimal): Decimal
    var
        GLSetup: Record "General Ledger Setup";
    begin
        GLSetup.Get();

        exit(Round(UnitAmount, GLSetup."Unit-Amount Rounding Precision"));
    end;

    procedure ValidateShortcutDimCode(FieldNumber: Integer; var ShortcutDimCode: Code[20])
    var
        DimMgt: Codeunit DimensionManagement;
        OldDimSetID: Integer;
    begin
        OldDimSetID := "Dimension Set ID";
        DimMgt.ValidateShortcutDimValues(FieldNumber, ShortcutDimCode, "Dimension Set ID");

        if OldDimSetID <> "Dimension Set ID" then begin
            Modify();
        end;
    end;

    procedure ShowDimensions()
    var
        DimMgt: Codeunit DimensionManagement;
        OldDimSetId: Integer;
    begin
        OldDimSetId := "Dimension Set ID";
        "Dimension Set ID" :=
          DimMgt.EditDimensionSet(
            Rec, "Dimension Set ID", StrSubstNo('%1', "No."),
            "Shortcut Dimension 1 Code", "Shortcut Dimension 2 Code");
        if OldDimSetId <> "Dimension Set ID" then begin
            SetCurrentFieldNum(FieldNo("Dimension Set ID"));
            ClearCurrentFieldNum(FieldNo("Dimension Set ID"));
            Modify(true);
        end;
    end;

    local procedure SetCurrentFieldNum(NewCurrentFieldNum: Integer): Boolean
    begin
        if CurrentFieldNum = 0 then begin
            CurrentFieldNum := NewCurrentFieldNum;
            exit(true);
        end;
        exit(false);
    end;

    local procedure ClearCurrentFieldNum(NewCurrentFieldNum: Integer)
    begin
        if CurrentFieldNum = NewCurrentFieldNum then
            CurrentFieldNum := 0;
    end;

    var
        InventorySetup: Record "Inventory Setup";
        NoSeries: Codeunit NoSeriesManagement;
        WorkLineMgmt: Codeunit "EBT Work Line Mgt";

        WorkHeader: Record "EBT Work Header";
        Item: Record Item;
        Text002Lbl: Label '%1 cannot be lower than the %2, which is %3.';
        Text003Lbl: Label '%1 cannot be higher than the %2, which is %3.';
        Text005Lbl: Label 'Changing %1 or %2 is not allowed';
        CurrentFieldNum: Integer;
}
