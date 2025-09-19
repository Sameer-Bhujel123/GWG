table 50103 "EBT Posted Work Line"
{
    Caption = 'Work BOM Line';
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
        }
        field(4; Description; Text[100])
        {
            Caption = 'Description';
            Editable = false;
        }
        field(5; "Location Code"; Code[20])
        {
            Caption = 'Location Code';
            TableRelation = Location.Code;
        }
        field(6; "Bin Code"; Code[20])
        {
            Caption = 'Bin Code';
            TableRelation = Bin.Code;
        }
        field(8; "Unit Of Measure Code"; Code[20])
        {
            Caption = 'Unit Of Measure Code';
            TableRelation = "Unit of Measure";
        }
        field(9; "Unit Amount"; Decimal)
        {
            Caption = 'Unit Amount';
        }
        field(10; "Quantity Per"; Decimal)
        {
            DataClassification = CustomerContent;
        }

        field(11; "Disassembly Line No."; Integer)
        {
            DataClassification = CustomerContent;

        }
        field(12; "Item Shpt. Entry No."; Integer)
        {
            DataClassification = ToBeClassified;
        }

        field(13; "Entry Type"; Option)
        {
            DataClassification = CustomerContent;
            Caption = 'Entry Type';
            OptionMembers = "Positive Adj.","Negative Adj.";
            OptionCaption = 'Positive Adjustment,Negative Adjustment';
        }
        field(16; "Variant Code"; Code[10])
        {
            Caption = 'Variant Code';
            TableRelation = "Item Variant".Code WHERE("Item No." = FIELD("Item No."),
                                                                             Code = FIELD("Variant Code"));

        }
        field(20; Quantity; Decimal)
        {
            Caption = 'Quantity';
            DataClassification = CustomerContent;
        }

        field(40; "Work No."; Code[20])
        {
            DataClassification = CustomerContent;
        }
        field(41; "Work Line No."; Integer)
        {
            DataClassification = CustomerContent;
        }
    }
    keys
    {
        key(PK; "Document No.", "Line No.")
        {
            Clustered = true;
        }
    }

}
