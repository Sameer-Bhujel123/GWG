page 50102 "EBT Work Order Lines"
{
    ApplicationArea = All;
    Caption = 'Work Lines';
    PageType = ListPart;
    SourceTable = "EBT Work Lines";
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(content)
        {
            repeater(General)
            {
                field("Item No."; Rec."Item No.")
                {
                    ToolTip = 'Specifies the value of the Item No. field.';

                    trigger OnValidate()
                    begin
                        Rec.CopyFromHeader();
                    end;
                }
                field(Description; Rec.Description)
                {
                    ToolTip = 'Specifies the value of the Description field.';
                }
                field("Zone Code"; Rec."Zone Code")
                {
                    ToolTip = 'Specifies the value of the Location Code field.';
                }
                field("Bin Code"; Rec."Bin Code")
                {
                    ToolTip = 'Specifies the value of the Bin Code field.';
                }

                field(Quantity; Rec.Quantity)
                {
                    ToolTip = 'Specifies the value of the Quantity field.';

                    trigger OnValidate()
                    begin
                        CurrPage.Update();
                    end;
                }

                field("Unit Of Measure"; Rec."Unit Of Measure Code")
                {
                    ToolTip = 'Specifies the value of the Unit Of Measure field.';
                }
                field("Unit Amount"; Rec."Unit Cost")
                {
                    ToolTip = 'Specifies the value of the Unit Amount field.';
                }
            }
        }

    }
}
