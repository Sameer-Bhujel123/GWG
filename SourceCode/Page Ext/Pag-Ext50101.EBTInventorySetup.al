namespace Rework.Rework;

using Microsoft.Inventory.Setup;

pageextension 50101 "EBT Inventory Setup" extends "Inventory Setup"
{
    layout
    {
        addlast(Numbering)
        {
            field("EBT Work Order Nos."; Rec."EBT Work Order Nos.")
            {
                ApplicationArea = All;
            }
            field("EBT Pstd Work Order Nos."; Rec."EBT Pstd Work Order Nos.")
            {
                ApplicationArea = All;


            }
        }
    }
}
