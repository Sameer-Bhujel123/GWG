namespace Rework.Rework;

using Microsoft.Foundation.AuditCodes;

tableextension 50101 "EBT Source Code Setup" extends "Source Code Setup"
{
    fields
    {
        field(50100; "EBT Work Order"; Code[10])
        {
            Caption = 'Work Order';
            DataClassification = CustomerContent;
            TableRelation = "Source Code";
        }
    }
}
