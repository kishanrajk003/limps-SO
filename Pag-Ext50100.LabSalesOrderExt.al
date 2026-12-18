pageextension 50100 "Lab SalesOrder Ext" extends "Sales Order"
{
    actions
    {
        addlast(Processing)
        {
            action(SyncToLab)
            {
                Caption = 'Sync to Lab';
                ApplicationArea = All;
                Image = SendTo;
                trigger OnAction()
                var
                    LabWebhook: Codeunit "Lab SalesOrder Webhook";
                begin
                    LabWebhook.SendSalesOrder(Rec);
                    Message('Sales order %1 sent to the lab.', Rec."No.");
                end;
            }
        }
    }
}