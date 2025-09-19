codeunit 50100 "EBT Work Line Mgt"
{
    procedure DeleteWorkLine(WorkHeader: Record "EBT Work Header")
    var
        WorkLine: Record "EBT Work Lines";
        ReservMgt: Codeunit "Reservation Management";
    begin
        WorkLine.Reset();
        WorkLine.SetRange("Document No.", WorkHeader."No.");
        if WorkLine.FindSet() then begin
            repeat
                WorkLine.Delete(true);
            until WorkLine.Next() = 0;
        end;
    end;
}
