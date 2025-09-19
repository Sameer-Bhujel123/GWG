table 50102 "EBT Posted Work Header"
{
    Caption = 'Posted Work Header';
    DataClassification = ToBeClassified;
    LookupPageId = "EBT Posted Work Orders";
    DrillDownPageId = "EBT Posted Work Orders";
    fields
    {
        field(1; "No."; Code[20])
        {
            Caption = 'No.';
        }
        field(2; "Item No."; Code[20])
        {
            Caption = 'Item No.';
            TableRelation = Item."No.";

        }
        field(3; "Location Code"; Code[20])
        {
            Caption = 'Location Code';
            TableRelation = Location.Code;
        }
        field(4; "Bin Code"; Code[20])
        {
            Caption = 'Bin Code';
            TableRelation = Bin.Code;
        }
        field(7; "Unit Of Measure Code"; Code[20])
        {
            Caption = 'Unit Of Measure';
            TableRelation = "Unit of Measure";
        }
        field(8; "Posting Date"; Date)
        {
            Caption = 'Posting Date ';
        }
        field(9; "Work No."; Code[20])
        {
            DataClassification = CustomerContent;
        }

        field(10; "User ID"; Code[50])
        {
            DataClassification = CustomerContent;
        }
        field(11; "Item Rcpt. Entry No."; Integer)
        {
            DataClassification = CustomerContent;
        }
        field(12; Description; Text[100])
        {
            DataClassification = ToBeClassified;
        }
        field(14; "Variant Code"; Code[10])
        {
            Caption = 'Variant Code';
        }
        field(18; Quantity; Decimal)
        {
            Caption = 'Quantity';
            DecimalPlaces = 0 : 5;
            MinValue = 0;
        }
        field(21; "Shortcut Dimension 1 Code"; Code[20])
        {
            CaptionClass = '1,2,1';
            Caption = 'Shortcut Dimension 1 Code';
            TableRelation = "Dimension Value".Code where("Global Dimension No." = const(1),
                                                          Blocked = const(false));
        }
        field(22; "Shortcut Dimension 2 Code"; Code[20])
        {
            CaptionClass = '1,2,2';
            Caption = 'Shortcut Dimension 2 Code';
            TableRelation = "Dimension Value".Code where("Global Dimension No." = const(2),
                                                          Blocked = const(false));

        }
        field(480; "Dimension Set ID"; Integer)
        {
            Caption = 'Dimension Set ID';
            Editable = false;
            TableRelation = "Dimension Set Entry";
        }
    }

    keys
    {
        key(PK; "No.")
        {
            Clustered = true;
        }
    }

    procedure Navigate()
    var
        NavigatePage: Page Navigate;
    begin
        NavigatePage.SetDoc("Posting Date", "No.");
        NavigatePage.SetRec(Rec);
        NavigatePage.Run();
    end;
}
