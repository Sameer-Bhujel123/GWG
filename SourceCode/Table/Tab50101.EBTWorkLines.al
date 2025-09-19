table 50101 "EBT Work Lines"
{
    Caption = 'Work Order Lines';
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Document No."; Code[20])
        {
            Caption = 'Document No.';
        }
        field(2; "Line No."; Integer)
        {
            Caption = 'Line No.';
        }
        field(3; "Item No."; Code[20])
        {
            Caption = 'Item No.';
            TableRelation = Item."No.";

            trigger OnValidate()
            var
                ItemRec: Record Item;
                WorkHeader: Record "EBT Work Header";
                ParentItemLbl: Label 'Parent Item %1 cannot be used in Work Lines.';
                ErrTxt: Text;
            begin
                WorkHeader.Reset();
                WorkHeader.SetRange("No.", "Document No.");
                WorkHeader.SetRange("Item No.", "Item No.");
                if not WorkHeader.IsEmpty then begin
                    ErrTxt := StrSubstNo(ParentItemLbl, "Item No.");
                    Error(ErrTxt);
                end;

                Clear(Description);

                if ItemRec.Get("Item No.") then begin
                    Description := ItemRec.Description;
                    "Unit Of Measure Code" := ItemRec."Base Unit of Measure";
                    "Unit Cost" := GetUnitCost();
                end;
            end;
        }
        field(4; Description; Text[100])
        {
            Caption = 'Description';
            Editable = false;
        }
        field(5; "Zone Code"; Code[20])
        {
            DataClassification = CustomerContent;
            TableRelation = Zone.Code where("Location Code" = field("Location code"));
        }
        field(6; "Bin Code"; Code[20])
        {
            Caption = 'Bin Code';
            TableRelation = Bin.Code where("Location Code" = field("Location code"), "Zone Code" = field("Zone Code"));
        }
        field(8; "Unit Of Measure Code"; Code[10])
        {
            Caption = 'Unit Of Measure Code';
            TableRelation = "Item Unit of Measure".Code where("Item No." = field("Item No."));

            trigger OnValidate()
            var
                UOMMgt: Codeunit "Unit of Measure Management";
            begin
                GetItem();
                "Qty. Rounding Precision" := UOMMgt.GetQtyRoundingPrecision(Item, "Unit of Measure Code");

                Validate(Quantity);
            end;
        }
        field(9; "Unit Cost"; Decimal)
        {
            Caption = 'Unit Cost';

            trigger OnValidate()
            var
                SkuItemUnitCost: Decimal;
            begin
                GetItem();

                if Item."Costing Method" = Item."Costing Method"::Standard then
                    if "Unit Cost" <> SkuItemUnitCost then
                        Error(
                                 Text99000002lBL,
                                 FieldCaption("Unit Cost"), Item.FieldCaption("Costing Method"), Item."Costing Method");

            end;
        }
        field(10; "Location code"; Code[20])
        {
            DataClassification = CustomerContent;
            TableRelation = Location.Code;
        }


        field(16; "Variant Code"; Code[10])
        {
            Caption = 'Variant Code';
            TableRelation = "Item Variant".Code WHERE("Item No." = FIELD("Item No."),
                                                                             Code = FIELD("Variant Code"));

            trigger OnValidate()
            var
                ItemVariant: Record "Item Variant";
            begin


                if "Variant Code" = '' then begin
                    GetItem();
                    Description := Item.Description;
                end else begin
                    ItemVariant.Get("Item No.", "Variant Code");
                    Description := ItemVariant.Description;
                end;
            end;
        }
        field(20; Quantity; Decimal)
        {
            Caption = 'Quantity';
            DataClassification = CustomerContent;
            trigger OnValidate()
            var
                UOMMgt: Codeunit "Unit of Measure Management";
                WorkOrderHeader: Record "EBT Work Header";
                WorkOrderLine: Record "EBT Work Lines";
            begin
                Quantity := UOMMgt.RoundAndValidateQty(Quantity, "Qty. Rounding Precision", FieldCaption(Quantity));
            end;
        }

        field(22; "Qty. Rounding Precision"; Decimal)
        {
            Caption = 'Qty. Rounding Precision';
            InitValue = 0;
            DecimalPlaces = 0 : 5;
            MinValue = 0;
            MaxValue = 1;
            Editable = false;
        }
    }
    keys
    {
        key(PK; "Document No.", "Line No.")
        {
            Clustered = true;
        }
    }


    trigger OnDelete()
    var
        WorkOrderHeader: Record "EBT Work Header";
    begin
        WorkHeader.Get("Document No.");
        WorkHeader.Quantity -= Rec.Quantity;
        WorkHeader.Modify();
    end;

    local procedure MaxValue(Value: Decimal; Value2: Decimal): Decimal
    begin
        if Value < Value2 then
            exit(Value2);

        exit(Value);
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

    procedure GetSourceCaption(): Text[80]
    begin
        exit(StrSubstNo('%1 %2', "Document No.", "Line No."));
    end;


    procedure IsInventoriableItem(): Boolean
    begin
        if "Item No." = '' then
            exit(false);
        GetItem();
        exit(Item.IsInventoriableType());
    end;


    local procedure RoundUnitAmount(UnitAmount: Decimal): Decimal
    var
        GLSetup: Record "General Ledger Setup";
    begin
        GLSetup.Get();

        exit(Round(UnitAmount, GLSetup."Unit-Amount Rounding Precision"));
    end;



    procedure ItemExists(ItemNo: Code[20]): Boolean
    var
        Item2: Record Item;
    begin
        if not Item2.Get(ItemNo) then
            exit(false);
        exit(true);
    end;

    procedure GetHeader(): Record "EBT Work Header"
    begin

        if (WorkHeader."No." <> "Document No.") and ("Document No." <> '') then
            WorkHeader.Get(Rec."Document No.");

        exit(WorkHeader)
    end;

    local procedure MinValue(Value: Decimal; Value2: Decimal): Decimal
    begin
        if Value < Value2 then
            exit(Value);

        exit(Value2);
    end;

    procedure RoundQty(var Qty: Decimal)
    var
        UOMMgt: Codeunit "Unit of Measure Management";
    begin
        Qty := UOMMgt.RoundQty(Qty, "Qty. Rounding Precision");
    end;

    local procedure GetItem()
    begin
        if Item."No." <> "Item No." then
            Item.Get("Item No.");
    end;



    procedure CopyFromHeader()
    var
        WorrkOrderHeader: Record "EBT Work Header";
    begin
        WorkHeader.Get(Rec."Document No.");
        Validate("Location code", WorkHeader."Location Code");
    end;


    var

        WorkHeader: Record "EBT Work Header";
        Item: Record Item;
        Text99000002Lbl: Label 'You cannot change %1 when %2 is ''%3''.';
        Text003Lbl: Label '%1 cannot be higher than the %2, which is %3.', Comment = '%1= Quantity to Disassemble, %2= Remaining Quantity %3= "Remaining Quantity"';
}
