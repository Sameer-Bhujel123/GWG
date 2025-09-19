namespace Rework.Rework;

using Microsoft.Inventory.Setup;
using Microsoft.Foundation.NoSeries;

tableextension 50100 "EBT Inventory Setup" extends "Inventory Setup"
{
    fields
    {
        field(50100; "EBT Work Order Nos."; Code[20])
        {
            Caption = 'Work Order Nos.';
            DataClassification = CustomerContent;
            TableRelation = "No. Series";
        }
        field(50101; "EBT Pstd Work Order Nos."; Code[20])
        {
            DataClassification = CustomerContent;
            TableRelation = "No. Series";
        }
    }
}
