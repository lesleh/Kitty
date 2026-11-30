/// The cat's pixel art. Edit the letters to redraw it; `Palette` lists what each letter means.
enum CatArt {
    /// The sitting cat. The eye whites ("W") are blank, because the pupils are drawn on top at run time.
    static let sitting = Sprite(
        """
        ......K..................K......
        ......KK................KK......
        ......KOK..............KOK......
        ......KPOK............KOPK......
        ......KPPOK..........KOPPK......
        ......KPPOOKKKKKKKKKKOOPPK......
        .....KOPPOOOOOODDOOOOOOPPOK.....
        .....KOOOOOOODODDODOOOOOOOK.....
        ....KOOOOOOOODOOOODOOOOOOOOK....
        ....KOOOOOOOOOOOOOOOOOOOOOOK....
        ....KOOOOOWWOOOOOOOOWWOOOOOK....
        ...KOOOOOWWWWOOOOOOWWWWOOOOOK...
        ...KOOOOOWWWWOOOOOOWWWWOOOOOK...
        ...KOOOOOOWWOOOOOOOOWWOOOOOOK...
        ...KOOOOOOOOOOPPPPOOOOOOOOOOK...
        ...KOOOOOOOLLLLPPLLLLOOOOOOOK...
        ....KOOOOOLLLKLKKLKLLLOOOOOK....
        ....KOOOOOLLLLKLLKLLLLOOOOOK.KK.
        ....KOOOOOOLLLLLLLLLLOOOOOOKKOOK
        .....KOOOOOOLLLLLLLLOOOOOOK.KDDK
        ......KKOOOOLLLLLLLLOOOOKK..KOOK
        .......KDOOOLLLLLLLLOOODK...KOOK
        .......KOOOOLLLLLLLLOOOOK...KDDK
        .......KDDOOOLLLLLLOOODDK...KOOK
        ......KOOOOOOLLLLLLOOOOOOK..KOOK
        .....KOODDOOOLLLLLLOOODDOOKKODDK
        .....KOOOOOOOOLLLLOOOOOOOOKOOOOK
        .....KOOOKLLLLKOOKLLLLKOOOKOOOK.
        .....KOOOKLLLLKOOKLLLLKOOOKOOK..
        ......KKKKKKKKKKKKKKKKKKKKKKK...
        """)

    /// Top-left corner of each 4 x 4 eye in `sitting`.
    static let eyes = [(x: 9, y: 10), (x: 19, y: 10)]

    /// Eye shapes drawn over the open eye. Each covers the 4 x 4 eye area.
    static let happyEye = Sprite(
        """
        OOOO
        OKKO
        KOOK
        OOOO
        """)

    static let sleepingEye = Sprite(
        """
        OOOO
        OOOO
        KOOK
        OKKO
        """)

    static let blinkingEye = Sprite(
        """
        OOOO
        OOOO
        KKKK
        OOOO
        """)

    static let heart = Sprite(
        """
        .KK.KK.
        KWRKRRK
        KRRRRRK
        .KRRRK.
        ..KRK..
        ...K...
        """)

    static let bigZ = Sprite(
        """
        KKKKK
        ...K.
        ..K..
        .K...
        KKKKK
        """)

    static let smallZ = Sprite(
        """
        KKK
        .K.
        KKK
        """)
}
