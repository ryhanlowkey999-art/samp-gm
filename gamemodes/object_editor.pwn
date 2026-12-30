// Editor mapping untuk object /ownerpanel (tersimpan di owner_objects.cfg)
#define DLG_OM      9906
#define DLG_OMOVE   9907

new gClip[MAX_PLAYERS][E_OWNER_OBJ], gUndo[MAX_PLAYERS][E_OWNER_OBJ];
new Float:gStep[MAX_PLAYERS], bool:gMoveDepot[MAX_PLAYERS];

stock IsMapper(playerid) return (admin_level[playerid] >= 7 && admin_logged[playerid]);
stock OmMsg(playerid, const text[]) return SendClientMessage(playerid, 0x00FF88FF, text);

stock FindOwnerObj(objectid)
{
    for(new i = 0; i < gOwnerObjCount; i++)
        if(gOwnerObjs[i][oModel] > 0 && gOwnerObjs[i][oObjID] == objectid) return i;
    return -1;
}

stock SelectedObj(playerid)
{
    new i = FindOwnerObj(gOwnerLastObj[playerid]);
    if(i == -1) OmMsg(playerid, "[MAP] Pilih object dulu: /osel atau /odekat");
    return i;
}

// slot bekas hapus dipakai lagi
stock AddOwnerObj(model, Float:x, Float:y, Float:z, Float:rx, Float:ry, Float:rz)
{
    new i = 0;
    while(i < gOwnerObjCount && gOwnerObjs[i][oModel] > 0) i++;
    if(i >= MAX_OWNER_OBJS) return -1;
    if(i == gOwnerObjCount) gOwnerObjCount++;
    gOwnerObjs[i][oModel] = model;
    gOwnerObjs[i][oX] = x; gOwnerObjs[i][oY] = y; gOwnerObjs[i][oZ] = z;
    gOwnerObjs[i][oRX] = rx; gOwnerObjs[i][oRY] = ry; gOwnerObjs[i][oRZ] = rz;
    gOwnerObjs[i][oObjID] = CreateDynamicObject(model, x, y, z, rx, ry, rz);
    SaveOwnerObjectsSilent();
    return i;
}

stock SpawnCopy(playerid, model, Float:x, Float:y, Float:z, Float:rx, Float:ry, Float:rz)
{
    new i = AddOwnerObj(model, x, y, z, rx, ry, rz);
    if(i == -1) return OmMsg(playerid, "[MAP] Batas object penuh, hapus sebagian dulu.");
    gOwnerLastObj[playerid] = gOwnerObjs[i][oObjID];
    Streamer_Update(playerid);
    EditDynamicObject(playerid, gOwnerObjs[i][oObjID]);
    return 1;
}

// titik di depan (f) dan di kanan (r) pemain
stock OffsetFromPlayer(playerid, Float:f, Float:r, &Float:dx, &Float:dy)
{
    new Float:a;
    GetPlayerFacingAngle(playerid, a);
    dx = f * floatsin(-a, degrees) + r * floatcos(a, degrees);
    dy = f * floatcos(-a, degrees) + r * floatsin(a, degrees);
}

CMD:om(playerid, params[])
{
    if(!IsMapper(playerid)) return 1;
    return ShowPlayerDialog(playerid, DLG_OM, DIALOG_STYLE_LIST, "Editor Mapping",
        "Pilih object (klik)\nPilih object terdekat\nEdit dengan mouse\nDuplikat\nSalin\nTempel di depanku\nGeser / putar\nHapus\nBatalkan hapus\nGeser / putar gudang stok",
        "Pilih", "Tutup");
}

CMD:osel(playerid, params[])
{
    if(!IsMapper(playerid)) return 1;
    SelectObject(playerid);
    return 1;
}

CMD:odekat(playerid, params[])
{
    if(!IsMapper(playerid)) return 1;
    new best = -1, Float:dist = 15.0;
    for(new i = 0; i < gOwnerObjCount; i++)
    {
        if(gOwnerObjs[i][oModel] <= 0) continue;
        new Float:d = GetPlayerDistanceFromPoint(playerid, gOwnerObjs[i][oX], gOwnerObjs[i][oY], gOwnerObjs[i][oZ]);
        if(d < dist) dist = d, best = i;
    }
    if(best == -1) return OmMsg(playerid, "[MAP] Tidak ada object panel dalam 15 meter.");
    gOwnerLastObj[playerid] = gOwnerObjs[best][oObjID];
    new msg[96];
    format(msg, sizeof(msg), "[MAP] Terpilih: model %d, jarak %.1f m", gOwnerObjs[best][oModel], dist);
    return OmMsg(playerid, msg);
}

CMD:oedit(playerid, params[])
{
    if(!IsMapper(playerid)) return 1;
    new i = SelectedObj(playerid);
    if(i != -1) EditDynamicObject(playerid, gOwnerObjs[i][oObjID]);
    return 1;
}

CMD:odup(playerid, params[])
{
    if(!IsMapper(playerid)) return 1;
    new i = SelectedObj(playerid);
    if(i == -1) return 1;
    new Float:dx, Float:dy;
    OffsetFromPlayer(playerid, 0.0, 1.0, dx, dy);
    return SpawnCopy(playerid, gOwnerObjs[i][oModel], gOwnerObjs[i][oX] + dx, gOwnerObjs[i][oY] + dy, gOwnerObjs[i][oZ],
        gOwnerObjs[i][oRX], gOwnerObjs[i][oRY], gOwnerObjs[i][oRZ]);
}

CMD:ocopy(playerid, params[])
{
    if(!IsMapper(playerid)) return 1;
    new i = SelectedObj(playerid);
    if(i == -1) return 1;
    gClip[playerid] = gOwnerObjs[i];
    return OmMsg(playerid, "[MAP] Disalin. Ketik /opaste untuk menempel.");
}

CMD:opaste(playerid, params[])
{
    if(!IsMapper(playerid)) return 1;
    if(gClip[playerid][oModel] <= 0) return OmMsg(playerid, "[MAP] Belum ada salinan, pakai /ocopy.");
    new Float:x, Float:y, Float:z, Float:dx, Float:dy;
    GetPlayerPos(playerid, x, y, z);
    OffsetFromPlayer(playerid, 3.0, 0.0, dx, dy);
    return SpawnCopy(playerid, gClip[playerid][oModel], x + dx, y + dy, z,
        gClip[playerid][oRX], gClip[playerid][oRY], gClip[playerid][oRZ]);
}

CMD:odel(playerid, params[])
{
    if(!IsMapper(playerid)) return 1;
    new i = SelectedObj(playerid);
    if(i == -1) return 1;
    gUndo[playerid] = gOwnerObjs[i];
    DestroyDynamicObject(gOwnerObjs[i][oObjID]);
    gOwnerObjs[i][oModel] = 0;
    SaveOwnerObjectsSilent();
    gOwnerLastObj[playerid] = INVALID_OBJECT_ID;
    return OmMsg(playerid, "[MAP] Dihapus. Salah hapus? Ketik /oundo");
}

CMD:oundo(playerid, params[])
{
    if(!IsMapper(playerid)) return 1;
    if(gUndo[playerid][oModel] <= 0) return OmMsg(playerid, "[MAP] Tidak ada yang bisa dikembalikan.");
    new i = AddOwnerObj(gUndo[playerid][oModel], gUndo[playerid][oX], gUndo[playerid][oY], gUndo[playerid][oZ],
        gUndo[playerid][oRX], gUndo[playerid][oRY], gUndo[playerid][oRZ]);
    if(i == -1) return OmMsg(playerid, "[MAP] Batas object penuh.");
    gOwnerLastObj[playerid] = gOwnerObjs[i][oObjID];
    gUndo[playerid][oModel] = 0;
    return OmMsg(playerid, "[MAP] Object dikembalikan.");
}

stock ShowMoveDialog(playerid)
{
    if(gStep[playerid] <= 0.0) gStep[playerid] = 0.5;
    new title[64];
    format(title, sizeof(title), "Geser %.2f m / putar %.0f derajat", gStep[playerid], gStep[playerid] * 30.0);
    return ShowPlayerDialog(playerid, DLG_OMOVE, DIALOG_STYLE_LIST, title,
        "Maju\nMundur\nKiri\nKanan\nNaik\nTurun\nPutar kiri\nPutar kanan\nUbah ukuran langkah", "Pilih", "Selesai");
}

stock MoveTarget(playerid, item)
{
    new Float:s = gStep[playerid], Float:dx, Float:dy, Float:dz, Float:da;
    switch(item)
    {
        case 0: OffsetFromPlayer(playerid, s, 0.0, dx, dy);
        case 1: OffsetFromPlayer(playerid, -s, 0.0, dx, dy);
        case 2: OffsetFromPlayer(playerid, 0.0, -s, dx, dy);
        case 3: OffsetFromPlayer(playerid, 0.0, s, dx, dy);
        case 4: dz = s;
        case 5: dz = -s;
        case 6: da = s * 30.0;
        case 7: da = s * -30.0;
        case 8: gStep[playerid] = (s >= 2.0) ? 0.1 : ((s >= 0.5) ? 2.0 : 0.5);
    }
    if(gMoveDepot[playerid])
    {
        if(!gDepotBuilt) return OmMsg(playerid, "[MAP] Gudang belum dipasang.");
        BuildDepot(gDepotX + dx, gDepotY + dy, gDepotZ + dz, gDepotA + da);
        SaveDepot();
        Streamer_Update(playerid);
    }
    else
    {
        new i = SelectedObj(playerid);
        if(i == -1) return 1;
        gOwnerObjs[i][oX] += dx; gOwnerObjs[i][oY] += dy; gOwnerObjs[i][oZ] += dz; gOwnerObjs[i][oRZ] += da;
        SetDynamicObjectPos(gOwnerObjs[i][oObjID], gOwnerObjs[i][oX], gOwnerObjs[i][oY], gOwnerObjs[i][oZ]);
        SetDynamicObjectRot(gOwnerObjs[i][oObjID], gOwnerObjs[i][oRX], gOwnerObjs[i][oRY], gOwnerObjs[i][oRZ]);
        SaveOwnerObjectsSilent();
    }
    return ShowMoveDialog(playerid);
}

stock Editor_OnDialog(playerid, dialogid, response, listitem)
{
    if(!response || !IsMapper(playerid)) return 1;
    if(dialogid == DLG_OMOVE) return MoveTarget(playerid, listitem);
    switch(listitem)
    {
        case 0: SelectObject(playerid);
        case 1: PC_EmulateCommand(playerid, "/odekat");
        case 2: PC_EmulateCommand(playerid, "/oedit");
        case 3: PC_EmulateCommand(playerid, "/odup");
        case 4: PC_EmulateCommand(playerid, "/ocopy");
        case 5: PC_EmulateCommand(playerid, "/opaste");
        case 6, 9:
        {
            gMoveDepot[playerid] = (listitem == 9);
            ShowMoveDialog(playerid);
        }
        case 7: PC_EmulateCommand(playerid, "/odel");
        case 8: PC_EmulateCommand(playerid, "/oundo");
    }
    return 1;
}
