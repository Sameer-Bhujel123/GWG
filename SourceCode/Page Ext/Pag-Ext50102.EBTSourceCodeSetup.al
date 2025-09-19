namespace Rework.Rework;

using Microsoft.Foundation.AuditCodes;

pageextension 50102 "EBT Source Code Setup" extends "Source Code Setup"
{
    layout
    {
        addlast(General)
        {
            field("EBT Work Order"; Rec."EBT Work Order")
            {
                ApplicationArea = All;
            }
        }
    }
}
