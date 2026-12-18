codeunit 50100 "Lab SalesOrder Webhook"
{
    TableNo = "Sales Header";

    trigger OnRun()
    begin
        SendSalesOrder(Rec);
    end;

    procedure SendSalesOrder(SalesHeader: Record "Sales Header")
    var
        SalesLine: Record "Sales Line";
        Payload: JsonObject;
        LinesArray: JsonArray;
        Client: HttpClient;
        Content: HttpContent;
        Headers: HttpHeaders;
        Response: HttpResponseMessage;
        Body: Text;
        ResponseText: Text;
    begin
        SalesHeader.TestField("Document Type", SalesHeader."Document Type"::Order);

        SalesLine.SetRange("Document Type", SalesHeader."Document Type");
        SalesLine.SetRange("Document No.", SalesHeader."No.");
        if SalesLine.FindSet() then
            repeat
                LinesArray.Add(RecordToJson(SalesLine));
            until SalesLine.Next() = 0;

        Payload.Add('event', 'salesorder.sync');
        Payload.Add('systemId', Format(SalesHeader.SystemId, 0, 4).ToLower());
        Payload.Add('header', RecordToJson(SalesHeader));
        Payload.Add('lines', LinesArray);
        Payload.WriteTo(Body);

        Content.WriteFrom(Body);
        Content.GetHeaders(Headers);
        Headers.Remove('Content-Type');
        Headers.Add('Content-Type', 'application/json');

        // Add auth here if the lab requires it:
        // Client.DefaultRequestHeaders.Add('Authorization', 'Bearer ' + Token);

        if not Client.Post(GetWebhookUrl(), Content, Response) then
            Error('Could not reach the webhook URL.');

        if not Response.IsSuccessStatusCode() then begin
            Response.Content.ReadAs(ResponseText);
            Error('Webhook failed: %1 %2\%3', Response.HttpStatusCode(), Response.ReasonPhrase(), ResponseText);
        end;
    end;

    local procedure RecordToJson(Variant: Variant): JsonObject
    var
        RecRef: RecordRef;
        FldRef: FieldRef;
        Obj: JsonObject;
        i: Integer;
        IntVal: Integer;
        DecVal: Decimal;
        BoolVal: Boolean;
    begin
        RecRef.GetTable(Variant);
        for i := 1 to RecRef.FieldCount() do begin
            FldRef := RecRef.FieldIndex(i);
            if FldRef.Type = FieldType::BLOB then
                continue;
            if FldRef.Class = FieldClass::FlowField then
                FldRef.CalcField();

            case FldRef.Type of
                FieldType::Integer, FieldType::BigInteger:
                    begin
                        IntVal := FldRef.Value;
                        Obj.Add(FldRef.Name, IntVal);
                    end;
                FieldType::Decimal:
                    begin
                        DecVal := FldRef.Value;
                        Obj.Add(FldRef.Name, DecVal);
                    end;
                FieldType::Boolean:
                    begin
                        BoolVal := FldRef.Value;
                        Obj.Add(FldRef.Name, BoolVal);
                    end;
                else
                    Obj.Add(FldRef.Name, Format(FldRef.Value, 0, 9)); // 9 = XML/ISO format for dates, GUIDs, options
            end;
        end;
        exit(Obj);
    end;

    local procedure GetWebhookUrl(): Text
    begin
        exit('https://inspect.hookdeck.com/e/3zz07qya6zi0fq');
    end;
}