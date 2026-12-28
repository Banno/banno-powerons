[* BNOLB.SLLISTBUILD.M2M.PRO
** Copyright 2023-2026, Jack Henry & Associates
**
** Modification History:
**   Ver. 1.0.0  01/24/24 10:00 MT TKainz - Original Programming
**   Ver. 1.1.0  12/28/26 12:00 MT TKainz - Retail Org. name record update
**               1. Added the ability to build the transfer 'from' list based on
**                  a specific SSN. When a Retail Org. member logs in, the
**                  associated Preference record locator code is passed back
**                  in the @RGUSERNUM2 variable. This locator code is then used
**                  to locate the corresponding name record and retrieve its SSN.
**                  Only shares and loans associated with this SSN will be
**                  included in the donor list per the Logic Mapping table below.
**
**                  If no value is passed back in @RGUSERNUM2 (indicating the
**                  member is not logged in as a Retail Org. member), the program
**                  retains Version 1 functionality, where the donor list is
**                  built solely based on the Primary member and associated
**                  Preference Access records.
**
**               2. Added share and loan level warning code handling. Shares/loans
**                  which have a targeted warning code will not be included in either
**                  the donor or recipient share/loan list.
** 
**               3. Removed any references to External Loans as they were not being
**                  completed implemented.
**
** These procedures serve the purpose of creating a list of eligible
** Shares and/or Loans based upon how the search parameters are set.
**
** Before calling the procedure 'BNOBUILDSHARELOANLIST', to generate
** your required Share/Loan list, 'INCLUDE' this file and the
** corresponding definitions file 'BNOLB.SLLISTBUILD.DEF' into your
** SpecFile. Additional library files which are required by this program
** and which also must be included into your SpecFile are:
** RD.GETDATA.DEF, RB.LISTEXPAND.DEF and RB.LISTEXPAND.
**
** The calling program must be sitting on the desired home account and
** the following parameter values must be set as desired before calling
** the 'BNOBUILDSHARELOANLISTINIT' procedure followed by the
** 'BNOBUILDSHARELOANLIST' procedure to generate the desired list of
** Shares/Loans.
**
**   BNOSLTYPE
**     Set to BNOSLTYPESHARE to target just Shares
**     Set to BNOSLTYPELOAN to target just Loans
**     Set to BNOSLTYPESHARELOAN to target both Shares and Loans
**      EG:      BNOSLTYPE=BNOSLTYPESHARELOAN
**      DEFAULT: BNOSLTYPESHARELOAN
**
**   BNOCROSSACCTACCESS
**     Set to TRUE to include cross-accounts based upon Preference
**     Access records under the home account. When including
**     cross-accounts, cross-account Shares/Loans will be targeted based
**     upon the BNOSLTYPE setting. 
**      EG:       BNOCROSSACCTACCESS=FALSE
**      DEFAULT:  FALSE
**
**   BNOSLCODE(x)
**     Set eligible Share codes (x) when looking for valid Shares.
**     Set to TRUE or FALSE for 'x' values BNOSHARECODESHARE,
**     BNOSHARECODEDRAFT, BNOSHARECODECERTIFICATE and BNOSHARECODECLUB.
**      EG:      BNOSLCODE(BNOSHARECODESHARE)=TRUE
**               BNOSLCODE(BNOSHARECODEDRAFT)=TRUE
**      DEFAULT: TRUE (for all 4 types)
**
**   BNOEXCLUDESHARETYPELIST, BNOEXCLUDELOANTYPELIST
**     Enter, in list format (i.e: 1,2,6-9,12) any Share or Loan types
**     which need to be excluded from the Share/Loan list.
**      EG:      BNOEXCLUDESHARETYPELIST="1,2,6-9,12"
**      DEFAULT: none (no Share or Loans types to be excluded).
**
**   BNOACCESSTYPE
**     Set to BNOACCESSTYPEIQ (inquiry), BNOACCESSTYPEXFEROUT (transfer out),
**     BNOACCESSTYPEXFERIN (transfer in) or BNOACCESSTYPEWD (transfer out)
**     to indicate the type of access the targeted share or loan must have
**     based upon the service code(s).
**      EG:      BNOACCESSTYPE=BNOACCESSTYPEIQ
**      DEFAULT: BNOACCESSTYPEIQ
**
**   BNOAVAILCALCMETHOD
**     When reporting the Share available balance, set to 0 to use the
**     SHARE:AVAILABLEBALANCE or set to 1 to deduct the SHARE:LOANPAYMENTHOLD
**     value from the SHARE: AVAILABLEBALANCE
**      EG:      BNOAVAILCALCMETHOD=1
**      DEFAULT: 0
**
**   BNOINCLUDECLOSED
**     Set to TRUE to include closed Shares and Loans.
**      EG:      TRUE
**      DEFAULT: FALSE
**
**   BNOINCLUDECHARGEDOFF
**     Set to TRUE to include charged-off Shares and Loans.
**      EG:      TRUE
**      DEFAULT: FALSE
**
****************************************** ADDED FOR VER. 1.1.0 ******************************************
**
**   BNOSSNTARGETNAMETYPES
**
**     This array represents the valid name types the program looks for when
**     looking for targeted name types under eligible shares and/or loans. This
**     boolean array is indexed by the name type ([share,loan,etc.]NAME:TYPE)
**      EG:      BNOSSNTARGETNAMETYPES(0)=TRUE Primary name types are valid
**               BNOSSNTARGETNAMETYPES(1)=TRUE Joint name types are valid
**      DEFAULT: No defaults - values must be set in the CFG Letter file
**
**                   LOGIC MAPPING Used when @RGUSERNUM2 passes back a name locator to target
**           |---------------------------------------------------------------------------------------------|
**           | Org Membership* | Linked Member* |                                                          |
**           |   (home acct)   |  (alt account) |    Account & Share/Loan Access                           |
**           |Mbr logged in as |   Linked as    |                                                          |
**           |-----------------|----------------|----------------------------------------------------------|
**           |    Primary      |     None       |  * All shares and loans on home account                  |
**           |-----------------|----------------|----------------------------------------------------------|
**           |    Primary      |    Primary     |  * All shares and loans on home account                  |
**           |                 |                |  * All shares and loans on the alternate account         |
**           |-----------------|----------------|----------------------------------------------------------|
**           |    Primary      | Acct Lvl Joint |  * All shares, loans on home account                     |
**           |                 |                |  * All non-certificate shares on the alternate account   |
**           |-----------------|----------------|----------------------------------------------------------|
**           |    Primary      |  Non-Primary   |  * All shares, loans on home account                     |
**           |                 | Non-Acct Joint |  * Only shares and loans on the alternate account        |
**           |                 |                |    which have the member’s name(SSN) under them as an    |
**           |                 |                |    approved name type                                    |
**           |-----------------|----------------|----------------------------------------------------------|
**           | Acct Lvl Joint  |     None       |  * All non-certificate shares on the home account        |
**           |-----------------|----------------|----------------------------------------------------------|
**           | Acct Lvl Joint  |    Primary     |  * All non-certificate shares on the home account        |
**           |                 |                |  * All shares and loans on the alternate account         |
**           |-----------------|----------------|----------------------------------------------------------|
**           | Acct Lvl Joint  | Acct Lvl Joint |  * All non-certificate shares on the home account        |
**           |                 |                |  * All non-certificate shares on the alternate account   |
**           |-----------------|----------------|----------------------------------------------------------|
**           | Acct Lvl Joint  |  Non-Primary   |  * All non-certificate shares on the home account        |
**           |                 | Non-Acct Joint |  * Only shares and loans on the alternate account        |
**           |                 |                |    which have the member’s name(SSN) under them as an    |
**           |                 |                |    approved name type                                    |
**           |-----------------|----------------|----------------------------------------------------------|
**           |  Non-Primary    |     None       |  * Only shares and loans on the home account which have  |
**           |   Non-Joint     |                |    the member’s name(SSN) under them as an approved name |
**           |                 |                |    type                                                  |
**           |-----------------|----------------|----------------------------------------------------------|
**           |  Non-Primary    |    Primary     |  * Only shares and loans on the home account which have  |
**           |   Non-Joint     |                |    the member’s name(SSN) under them as an approved name |
**           |                 |                |    type                                                  |
**           |                 |                |  * All shares and loans on the alternate account         |
**           |-----------------|----------------|----------------------------------------------------------|
**           |  Non-Primary    | Acct Lvl Joint |  * Only shares and loans on the home account which have  |
**           |   Non-Joint     |                |    the member’s name(SSN) under them as an approved name |
**           |                 |                |    type                                                  |
**           |                 |                |  * All non-certificate shares on the alternate account   |
**           |-----------------|----------------|----------------------------------------------------------|
**           |  Non-Primary    |  Non-Primary   |  * Only shares and loans on the home account which have  |
**           |   Non-Joint     | Non-Acct Joint |    the member’s name(SSN) under them as an approved name |
**           |                 |                |    type                                                  |
**           |                 |                |  * Only shares and loans on the alternet account         |
**           |                 |                |    which have the member’s name(SSN) under them as an    |
**           |                 |                |    approved name type                                    |
**           |-----------------|----------------|----------------------------------------------------------|
**           |-----------------|----------------|----------------------------------------------------------|
**           | When evaluating an alternate (cross) account, where the targeted SSN does not appear as     |
**           | a primary or joint name record at the account level, a share or loan will only be added  to |
**           | the share/loan list if an eligible name type record is found with the targeted SSN under the|
**           | share or loan.                                                                              |
**           |---------------------------------------------------------------------------------------------|
**           | * Note: Org Membership refers to the current (home) account being accessed. Linked Member   |
**           |   refers to an alternet account linked to the home account via Preference Access record(s)  |
**           |---------------------------------------------------------------------------------------------|
**
********************************************************************************
** RETURNS
**  The following data is returned by these procedures: Lists (arrays) of
**  Shares and Loans per the program parameters along with basic
**  information from the Shares and Loans. Share/Loan information is contained
**  in arrays which are indexed by the share or loan ordinal (x). There can be
**  up to 200 shares and/or loans indexed by this program. The following values
**  can be referenced once the call to BNOBUILDSHARELOANLIST has been
**  successfully completed. Array indexing starts at 1.
**
**  Shares:
**   BNOSHARECOUNT=the number of valid shares found
**   BNOTOTALSHAREBALANCE=Total targeted Share balances
**
**   BNOSHAREACCTNUM(x)=ACCOUNT:NUMBER the share is under
**   BNOSHAREID(x)=SHARE:ID
**   BNOSHARETYPE(x)=SHARE:TYPE
**   BNOSHAREDESC(x)=SHARE:DESCRIPTION
**   BNOSHAREIQFFLAG(x)=account access IQ flag
**   BNOSHAREXFERINFLAG(x)=account access xfer in flag
**   BNOSHAREXFEROUTFLAG(x)=account access xfer out flag
**   BNOSHAREWDFLAG(x)=account access WD flag
**   BNOSHAREAVAILBAL(x)=SHARE:AVAILABLEBALANCE or
**                       SHARE:AVAILABLEBALANCE-SHARE:LOANPAYMENTHOLD
**                       depending upon BNOAVAILCALCMETHOD setting
**   BNOSHAREBALANCE(x)=SHARE:BALANCE
**   BNOSHARECODE(x)=SHARE:SHARECODE
**   BNOSHAREMATURITYDATE(x)=SHARE:MATURITYDATE
**   BNOSHARENICKNAME(x)=SHARE:NICKNAME
**   BNOSHAREXACCTPRIMARYNAME(x)=Cross account primary member's long name
**   BNOSHAREOPENDATE(x)=SHARE:OPENDATE
**   BNOSHARECLOSEDATE(x)=SHARE:CLOSEDATE
**   BNOSHARECHARGEOFFDATE(x)=SHARE:CHARGEOFFDATE
**
**  Loans:
**   BNOLOANCOUNT=the number of valid Loans found
**   BNOTOTALLOANBALANCE=total targeted Loan balances
**
**   BNOLOANIQFLAG(x)=account access IQ flag
**   BNOLOANXFERINFLAG(x)=account access xfer in flag
**   BNOLOANXFEROUTFLAG(x)=account access xfer out flag
**   BNOLOANWDFLAG(x)=account access WD flag
**   BNOLOANACCTNUM(x)=ACCOUNT:NUMBER the Loan is under
**   BNOLOANID(x)=LOAN:ID
**   BNOLOANTYPE(x)=LOAN:TYPE
**   BNOLOANDESC(x)=LOAN:DESCRIPTION
**   BNOLOANBALANCE(x)=LOAN:BALANCE
**   BNOLOANDUEDATE(x)=LOAN:DUEDATE
**   BNOLOANPAYMENT(x)=LOAN:PAYMENT
**   BNOLOANPAYMENTDUE(x)=LOAN:PAYMENTDUE
**   BNOLOANPASTDUEAMOUNT(x)=LOAN:PASTDUEAMOUNT
**   BNOLOANPMTBUCKETAMT(x)=Calculated payment based upon
**                          Loan payment bucket values
**   BNOLOANLOANCODE(x)=LOAN:LOANCODE
**   BNOLOANCREDITLIMIT(x)=LOAN:CREDITLIMIT
**   BNOLOANEFFECTIVEBAL(x)=LOAN:BALANCE
**   BNOLOANAVAILCREDIT(x)=LOAN:AVAILABLECREDIT
**   BNOLOANNICKNAME(x)=LOAN:NICKNAME
**   BNOLOANXACCTPRIMARYNAME(x)=Cross account primary member's long name
**   BNOLOANOPENDATE(x)=LOAN:OPENDATE
**   BNOLOANCLOSEDATE(x)=LOAN:CLOSEDATE
**   BNOLOANCHARGEOFFDATE(x)=LOAN:CHARGEOFFDATE
**
*]

PROCEDURE BNOBUILDSHARELOANLISTINIT
[* Initialize Share/Loan list build values and program
** defaults
*]
 BNOSLTYPE=BNOSLTYPESHARELOAN
 BNOCROSSACCTACCESS=BNOFALSE
 BNOSLCODE(BNOSHARECODESHARE)=BNOTRUE
 BNOSLCODE(BNOSHARECODEDRAFT)=BNOTRUE
 BNOSLCODE(BNOSHARECODECERTIFICATE)=BNOTRUE
 BNOSLCODE(BNOSHARECODECLUB)=BNOTRUE
 BNOEXCLUDESHARETYPELIST="none"
 BNOEXCLUDELOANTYPELIST="none"
 BNOINCLUDECLOSED=BNOFALSE
 BNOINCLUDECHARGEDOFF=BNOFALSE
 BNOACCESSTYPE=BNOACCESSTYPEIQ
 BNOAVAILCALCMETHOD=0
 BNOSERVICELISTSETFLAG=BNOFALSE
 BNOEXCLUDESHARELISTSETFLAG=BNOFALSE
 BNOEXCLUDELOANLISTSETFLAG=BNOFALSE

 BNOSHARECODECHR(BNOSHARECODESHARE)="share"
 BNOSHARECODECHR(BNOSHARECODEDRAFT)="draft"
 BNOSHARECODECHR(BNOSHARECODECERTIFICATE)="certificate"
 BNOSHARECODECHR(BNOSHARECODECLUB)="club"

 BNOLOANCODECHR(BNOLOANCODECLOSEDEND)="closed end"
 BNOLOANCODECHR(BNOLOANCODEOPENEND)="open end"
 BNOLOANCODECHR(BNOLOANCODELOC)="line of credit"
 BNOLOANCODECHR(BNOLOANCODECC)="credit card"
 BNOLOANCODECHR(BNOLOANCODELEASE)="lease"
 BNOLOANCODECHR(BNOLOANCODEAVGDAILYBALLOC)="avg daily bal loc"
 BNOLOANCODECHR(BNOLOANCODELOCCOMBO)="loc combination"

 BNOACCESSTYPECHR(BNOACCESSTYPEIQ)="Inquiry"
 BNOACCESSTYPECHR(BNOACCESSTYPEXFEROUT)="Xfer Out"
 BNOACCESSTYPECHR(BNOACCESSTYPEXFERIN)="Xfer In"
 BNOACCESSTYPECHR(BNOACCESSTYPEWD)="Withdrawal"

 BNOSLTYPECHR(BNOSLTYPESHARE)="Shares Only"
 BNOSLTYPECHR(BNOSLTYPELOAN)="Loans Only"
 BNOSLTYPECHR(BNOSLTYPESHARELOAN)="Shares and Loans"

 CALL BNOSETUSERHBENABLE                  [PREFERENCE:HBENABLE]
 BNOSYMXINSTANCE=@SYMXINSTANCEID
 BNOSYMXCLIENTNUM=@CLIENTNUMBER
 BNOFINDACCTNUM=""

 BNOSHARECOUNT=0
 BNOTOTALSHAREBALANCE=$0.00

 BNOLOANCOUNT=0
 BNOTOTALLOANBALANCE=$0.00

 BNOLISTBUILDBASISCHR(BNOLISTBUILDBASISPRIMARY)="by Primary"
 BNOLISTBUILDBASISCHR(BNOLISTBUILDBASISSSN)="by SSN"

 IF BNOWARNINGSSHARELIST="" THEN
  BNOWARNINGSSHARELIST="none"
 LELISTINPUT=BNOWARNINGSSHARELIST
 CALL LISTEXPAND
 FOR BNOLELISTLOOP=0 TO BNOWARNINGSMAX
  DO
   BNOWARNINGSSHARE(BNOLELISTLOOP)=LELIST(BNOLELISTLOOP)
  END

 IF BNOWARNINGSLOANLIST="" THEN
  BNOWARNINGSLOANLIST="none"
 LELISTINPUT=BNOWARNINGSLOANLIST
 CALL LISTEXPAND
 FOR BNOLELISTLOOP=0 TO BNOWARNINGSMAX
  DO
   BNOWARNINGSLOAN(BNOLELISTLOOP)=LELIST(BNOLELISTLOOP)
  END
END

PROCEDURE BNOBUILDSHARELOANLIST
[* Based upon the program settings, the program branches off to
** gather Share and/or Loan data.
**
** The logic used to build the share/loan list depends on the BNOLISTBUILDBASIS
** value. See detailed header info above.
**
** PASS    BNOLISTBUILDBASIS      Method to be used in building the S/L list.
** PASS    BNONAMEISACCTPRIMARY   Is the logged in member the primary name record?
** PASS    BNONAMEISACCTJOINT     Is the logged in member an account joint name record?
*]
 IF BNOSLTYPE=BNOSLTYPESHARE OR BNOSLTYPE=BNOSLTYPESHARELOAN THEN
  CALL BNOBUILDSHARELIST

 IF BNOSLTYPE=BNOSLTYPELOAN OR BNOSLTYPE=BNOSLTYPESHARELOAN THEN
  DO
   CALL BNOBUILDLOANLIST
  END

 BNOSHARELOANCOUNT=BNOSHARECOUNT+BNOLOANCOUNT
END

PROCEDURE BNOBUILDSHARELIST
[* Build a list of valid shares. This procedure performs preliminary checking
** to only allow Shares which are not charged-off, which are not invalid
** share types (based upon the settings) and are a valid share code.
*]
 CALL BNOSETSERVICELISTS
 CALL BNOSETEXCLUDESHARELIST
 BNOSHARECOUNT=0
 BNOTOTALSHAREBALANCE=$0.00
 BNOSLWARNINGFOUND=FALSE

 FOR EACH SHARE WITH ((BNOINCLUDECLOSED=BNOTRUE OR
                      (BNOINCLUDECLOSED=BNOFALSE AND
                       SHARE:CLOSEDATE=BNODATENULL)) AND
                      (BNOINCLUDECHARGEDOFF=BNOTRUE OR
                      (BNOINCLUDECHARGEDOFF=BNOFALSE AND
                       SHARE:CHARGEOFFDATE=BNODATENULL)) AND
                       BNOSLCODE(SHARE:SHARECODE)=BNOTRUE AND
                       BNOEXCLUDESHARETYPEALLFLAG=BNOFALSE AND
                       BNOEXCLUDESHARETYPES(SHARE:TYPE)=BNOFALSE)
  DO
   BNOCROSSACCTFLAG=BNOFALSE
   BNOACCESSIQFLAG=BNOTRUE
   BNOACCESSXFEROUTFLAG=BNOTRUE
   BNOACCESSXFERINFLAG=BNOTRUE
   BNOACCESSWDFLAG=BNOTRUE
   BNOALLOWSLFLAG=FALSE
   BNOSLWARNINGFOUND=FALSE

   BNODEBUGMSG="ASSESSING SHARE:"+ACCOUNT:NUMBER+" S "+SHARE:ID+
               "  BNOLISTBUILDBASIS:"+BNOLISTBUILDBASISCHR(BNOLISTBUILDBASIS)
   CALL BNODEBUGMSGADD
   
   FOR BNOWARNINGLOOP=1 TO BNOWARNINGSMAX 
    DO
     IF BNOWARNINGSSHARE(BNOWARNINGLOOP)=TRUE AND
        ANYWARNING(SHARE,BNOWARNINGLOOP) THEN
      DO
       BNOSLWARNINGFOUND=TRUE
       BNODEBUGMSG=FORMAT("Acct "+ACCOUNT:NUMBER+" share "+SHARE:ID+
                          " WARNING 999 FOUND",BNOWARNINGLOOP)
       CALL BNODEBUGMSGADD
       BNOWARNINGLOOP=BNOWARNINGSMAX
      END
    END

   IF BNOLISTBUILDBASIS=BNOLISTBUILDBASISSSN THEN
    DO
     BNODEBUGMSG=BNODEBUGMSG+" "+BNOTARGETNAMESSN            
     CALL BNODEBUGMSGADD
    END
   BNODEBUGMSG=FORMAT("BNONAMEISACCTPRIMARY:9  ",BNONAMEISACCTPRIMARY)+
               FORMAT("BNONAMEISACCTJOINT:9",BNONAMEISACCTJOINT)
   CALL BNODEBUGMSGADD
   BNOTARGETNAMEFOUND=FALSE

   IF BNOLISTBUILDBASIS=BNOLISTBUILDBASISPRIMARY THEN
    BNOTARGETNAMEFOUND=TRUE
   ELSE IF BNOLISTBUILDBASIS=BNOLISTBUILDBASISSSN THEN
    DO
     IF BNONAMEISACCTPRIMARY=TRUE OR
       (BNONAMEISACCTJOINT=TRUE AND SHARE:SHARECODE<>2) THEN
      DO
       BNOTARGETNAMEFOUND=TRUE

       BNODEBUGMSG="TARGETNAMEFOUND - ACCT PRIMARY OR ACCT JOINT"
       CALL BNODEBUGMSGADD
      END
     ELSE
      DO
       FOR EACH SHARE NAME WITH (SHARE NAME:DEATHDATE=BNODATENULL AND
      (SHARE NAME:EXPIRATIONDATE=BNODATENULL OR
       SHARE NAME:EXPIRATIONDATE>SYSTEMDATE) AND
       SHARE NAME:EFFECTIVEDATE<=SYSTEMDATE)
        DO
         IF SHARE NAME:SSN=BNOTARGETNAMESSN AND
            BNOSSNTARGETNAMETYPES(SHARE NAME:TYPE)=TRUE THEN
          BNOTARGETNAMEFOUND=TRUE
        END UNTIL BNOTARGETNAMEFOUND=TRUE

      END [FOR EACH SHARE NAME]
    END [IF BNOLISTBUILDBASIS=BNOLISTBUILDBASISSSN]

   IF BNOTARGETNAMEFOUND=TRUE AND
      BNOSLWARNINGFOUND=FALSE THEN
    BNOALLOWSLFLAG=TRUE

   IF BNOALLOWSLFLAG=TRUE THEN
    DO
     BNODEBUGMSG="Adding Share to share list"
     CALL BNODEBUGMSGADD
     CALL BNOADDTOSHARELIST
    END

  END [FOR EACH SHARE]

 UNTIL BNOSHARECOUNT>=BNOSHAREARRAYMAX

 IF BNOCROSSACCTACCESS=BNOTRUE THEN
  DO
   BNOCROSSACCTSLTYPE=BNOSLTYPESHARE
   CALL BNOADDCROSSACCOUNTS
  END
END

PROCEDURE BNOADDTOSHARELIST
[* Check that target Share is valid and if so, add
** it to the array of Shares
*]
 CALL BNOCHECKUSERHBENABLE

[Check service codes]
 BNOSERVICEXFERINFLAG=BNOFALSE
 BNOSERVICEXFEROUTFLAG=BNOFALSE
 BNOSERVICEWDFLAG=BNOFALSE

 IF BNOSERVICEXFERINALLFLAG=BNOTRUE THEN
  BNOSERVICEXFERINFLAG=BNOTRUE
 IF BNOSERVICEXFEROUTALLFLAG=BNOTRUE THEN
  BNOSERVICEXFEROUTFLAG=BNOTRUE
 IF BNOSERVICEWDALLFLAG=BNOTRUE THEN
  BNOSERVICEWDFLAG=BNOTRUE

 BNOSVCCODELOOP=1
 WHILE (BNOSERVICEXFERINFLAG=BNOFALSE OR
        BNOSERVICEXFEROUTFLAG=BNOFALSE OR
        BNOSERVICEWDFLAG=BNOFALSE) AND
        BNOSVCCODELOOP<=BNOSVCCODEMAX
  DO
   IF BNOSERVICEXFERINLIST(BNOSVCCODELOOP)=BNOTRUE THEN
    DO
     IF ANYSERVICE(SHARE,BNOSVCCODELOOP) THEN
      BNOSERVICEXFERINFLAG=BNOTRUE
    END
   IF BNOSERVICEXFEROUTLIST(BNOSVCCODELOOP)=BNOTRUE THEN
    DO
     IF ANYSERVICE(SHARE,BNOSVCCODELOOP) THEN
      BNOSERVICEXFEROUTFLAG=BNOTRUE
    END
   IF BNOSERVICEWDLIST(BNOSVCCODELOOP)=BNOTRUE THEN
    DO
     IF ANYSERVICE(SHARE,BNOSVCCODELOOP) THEN
      BNOSERVICEWDFLAG=BNOTRUE
    END
   BNOSVCCODELOOP=BNOSVCCODELOOP+1
  END

 IF BNOSERVICEXFERINFLAG=BNOFALSE THEN
  BNOACCESSXFERINFLAG=BNOFALSE
 IF BNOSERVICEXFEROUTFLAG=BNOFALSE THEN
  BNOACCESSXFEROUTFLAG=BNOFALSE
 IF BNOSERVICEWDFLAG=BNOFALSE THEN
  BNOACCESSWDFLAG=BNOFALSE

 BNOACCESSFLAG=BNOFALSE
 IF BNOACCESSTYPE=BNOACCESSTYPEIQ AND
    BNOACCESSIQFLAG=BNOTRUE THEN
  BNOACCESSFLAG=BNOTRUE
 ELSE IF BNOACCESSTYPE=BNOACCESSTYPEXFERIN AND
         BNOACCESSXFERINFLAG=BNOTRUE THEN
  BNOACCESSFLAG=BNOTRUE
 ELSE IF BNOACCESSTYPE=BNOACCESSTYPEXFEROUT AND
         BNOACCESSXFEROUTFLAG=BNOTRUE THEN
  BNOACCESSFLAG=BNOTRUE
 ELSE IF BNOACCESSTYPE=BNOACCESSTYPEWD AND
         BNOACCESSWDFLAG=BNOTRUE THEN
  BNOACCESSFLAG=BNOTRUE

[*  Now remove access based on restrictions
*]
 IF SHARE:AVAILABLEBALANCE<=$0.00 AND
   (BNOACCESSTYPE=BNOACCESSTYPEXFEROUT OR
    BNOACCESSTYPE=BNOACCESSTYPEWD) THEN
  BNOACCESSFLAG=BNOFALSE

[*  This block of code just checks for duplicates since ACCESS records
**  can point to duplicate shares/loans.
*]
 IF BNOCROSSACCTFLAG=BNOFALSE THEN
  BNOSLIDFOUND=BNOFALSE
 ELSE
  DO
   BNOFINDID=SHARE:ID
   BNOFINDACCTNUM=ACCOUNT:NUMBER
   CALL BNOFINDSHAREACCT
  END

 IF BNOACCESSFLAG=BNOTRUE AND BNOSLIDFOUND=BNOFALSE THEN
  DO
   BNOSHARECOUNT=BNOSHARECOUNT+1

   BNOSHAREXACCTPRIMARYNAME(BNOSHARECOUNT)=""
   BNOSHAREAVAILBAL(BNOSHARECOUNT)=$0.00

   IF BNOCROSSACCTFLAG=BNOTRUE THEN
    BNOSHAREXACCTPRIMARYNAME(BNOSHARECOUNT)=NAME:LONGNAME
   BNOSHAREACCTNUM(BNOSHARECOUNT)=ACCOUNT:NUMBER
   BNOSHAREID(BNOSHARECOUNT)=SHARE:ID
   BNOSHARETYPE(BNOSHARECOUNT)=SHARE:TYPE
   BNOSHAREDESC(BNOSHARECOUNT)=SHARE:DESCRIPTION
   BNOSHAREIQFLAG(BNOSHARECOUNT)=BNOACCESSIQFLAG
   BNOSHAREXFERINFLAG(BNOSHARECOUNT)=BNOACCESSXFERINFLAG
   BNOSHAREXFEROUTFLAG(BNOSHARECOUNT)=BNOACCESSXFEROUTFLAG
   BNOSHAREWDFLAG(BNOSHARECOUNT)=BNOACCESSWDFLAG
   BNOSHAREAVAILBAL(BNOSHARECOUNT)=SHARE:AVAILABLEBALANCE
   IF BNOAVAILCALCMETHOD=1 THEN
    BNOSHAREAVAILBAL(BNOSHARECOUNT)=
     BNOSHAREAVAILBAL(BNOSHARECOUNT)-SHARE:LOANPAYMENTHOLD
   BNOSHARESORTORDER(BNOSHARECOUNT)=0
   BNOSHAREBALANCE(BNOSHARECOUNT)=SHARE:BALANCE
   BNOSHARECODE(BNOSHARECOUNT)=SHARE:SHARECODE
   BNOSHAREMATURITYDATE(BNOSHARECOUNT)=SHARE:MATURITYDATE
   BNOTOTALSHAREBALANCE=BNOTOTALSHAREBALANCE+SHARE:BALANCE
   BNOSHARENICKNAME(BNOSHARECOUNT)=SHARE:NICKNAME
   BNOSHAREOPENDATE(BNOSHARECOUNT)=SHARE:OPENDATE
   BNOSHARECLOSEDATE(BNOSHARECOUNT)=SHARE:CLOSEDATE
   BNOSHARECHARGEOFFDATE(BNOSHARECOUNT)=SHARE:CHARGEOFFDATE
  END
END

PROCEDURE BNOADDCROSSACCOUNTS
[* Review the current Preference Access records on the account
** to add cross account Shares and/or Loans as appropriate
**
** PASS    BNOTARGETNAMESSN  Target SSN to match when BNOLISTBUILDBASIS=BNOLISTBUILDBASISSSN
*]

 FOR EACH PREFERENCE WITH (PREFERENCE:LOCATOR=@PREFLOCATOR)
  DO
   FOR EACH PREFERENCE ACCESS WITH
    ((PREFERENCE ACCESS:ACCESSTYPE=BNOACCESSRECTYPEXFEROUT OR
      PREFERENCE ACCESS:ACCESSTYPE=BNOACCESSRECTYPEALTACCT) AND
     (PREFERENCE ACCESS:IDTYPE=2 OR
    ((PREFERENCE ACCESS:IDTYPE=0 AND
      BNOCROSSACCTSLTYPE=BNOSLTYPESHARE) OR
     (PREFERENCE ACCESS:IDTYPE=1 AND
      BNOCROSSACCTSLTYPE=BNOSLTYPELOAN))))
    DO
     BNOACCESSRECIQFLAG=BNOFALSE
     BNOACCESSRECXFEROUTFLAG=BNOFALSE
     BNOACCESSRECXFERINFLAG=BNOFALSE
     BNOACCESSRECWDFLAG=BNOFALSE

     IF PREFERENCE ACCESS:ACCESSTYPE=BNOACCESSRECTYPEXFEROUT THEN
      BNOACCESSRECXFERINFLAG=BNOTRUE
     ELSE IF PREFERENCE ACCESS:ACCESSTYPE=BNOACCESSRECTYPEALTACCT THEN
      DO
       IF PREFERENCE ACCESS:ENABLEINQUIRY=BNOTRUE THEN
        BNOACCESSRECIQFLAG=BNOTRUE
       IF PREFERENCE ACCESS:ENABLEDEPOSIT=BNOTRUE THEN
        BNOACCESSRECXFERINFLAG=BNOTRUE
       IF PREFERENCE ACCESS:ENABLEWITHDRAWAL=BNOTRUE THEN
        DO
         BNOACCESSRECXFEROUTFLAG=BNOTRUE
         BNOACCESSRECWDFLAG=BNOTRUE
        END
      END

     BNOPREFACCESSIDTYPE=PREFERENCE ACCESS:IDTYPE
     BNOPREFACCESSID=PREFERENCE ACCESS:ID
     FOR ACCOUNT PREFERENCE ACCESS:ACCOUNTNUMBER
      DO
       BNONAMEISALTPRIMARY=FALSE
       BNONAMEISALTJOINT=FALSE
       BNOALLOWSLFLAG=FALSE
       
       FOR EACH NAME WITH (BNOALLOWSLFLAG=FALSE AND
                           NAME:DEATHDATE=BNODATENULL AND
                          (NAME:EXPIRATIONDATE=BNODATENULL OR NAME:EXPIRATIONDATE>SYSTEMDATE) AND
                           NAME:EFFECTIVEDATE<=SYSTEMDATE AND
                           NAME:SSN<>"" AND
                           NAME:SSN=BNOTARGETNAMESSN AND
                          (NAME:TYPE=0 OR NAME:TYPE=1))
        DO
         BNOALLOWSLFLAG=TRUE
         BNONAMEISALTPRIMARY=FALSE
         BNONAMEISALTJOINT=FALSE

         IF NAME:TYPE=0 THEN
          BNONAMEISALTPRIMARY=TRUE
         ELSE IF NAME:TYPE=1 THEN
          BNONAMEISALTJOINT=TRUE
	  
        END UNTIL BNOALLOWSLFLAG=TRUE
       BNODEBUGMSG="CHECKING CROSS ACCOUNT "+ACCOUNT:NUMBER+".  "+
                    FORMAT("BNONAMEISALTPRIMARY:9  ",BNONAMEISALTPRIMARY)+
                    FORMAT("BNONAMEISALTJOINT:9  ",BNONAMEISALTJOINT)
       CALL BNODEBUGMSGADD

       IF BNOCROSSACCTSLTYPE=BNOSLTYPESHARE AND
         (BNOPREFACCESSIDTYPE=2 OR
          BNOPREFACCESSIDTYPE=0) THEN
        DO
         FOR EACH SHARE WITH ((BNOINCLUDECLOSED=BNOTRUE OR
                              (BNOINCLUDECLOSED=BNOFALSE AND
                               SHARE:CLOSEDATE=BNODATENULL)) AND
                              (BNOINCLUDECHARGEDOFF=BNOTRUE OR
                              (BNOINCLUDECHARGEDOFF=BNOFALSE AND
                               SHARE:CHARGEOFFDATE=BNODATENULL)) AND
                               BNOSLCODE(SHARE:SHARECODE)=BNOTRUE AND
                               BNOEXCLUDESHARETYPEALLFLAG=BNOFALSE AND
                               BNOEXCLUDESHARETYPES(SHARE:TYPE)=BNOFALSE)
          DO
           BNOSLWARNINGFOUND=FALSE
           FOR BNOWARNINGLOOP=1 TO BNOWARNINGSMAX 
            DO
             IF BNOWARNINGSSHARE(BNOWARNINGLOOP)=TRUE AND
                ANYWARNING(SHARE,BNOWARNINGLOOP) THEN
	      DO
               BNOSLWARNINGFOUND=TRUE
               BNODEBUGMSG=FORMAT("Acct "+ACCOUNT:NUMBER+" share "+SHARE:ID+
                          " WARNING 999 FOUND",BNOWARNINGLOOP)
               CALL BNODEBUGMSGADD
	       BNOWARNINGLOOP=BNOWARNINGSMAX
	      END
            END
           IF BNOPREFACCESSIDTYPE=2 OR
             (BNOPREFACCESSIDTYPE=0 AND BNOPREFACCESSID=SHARE:ID) THEN
            DO
             BNOCROSSACCTFLAG=BNOTRUE
             BNOACCESSIQFLAG=BNOACCESSRECIQFLAG
             BNOACCESSXFEROUTFLAG=BNOACCESSRECXFEROUTFLAG
             BNOACCESSXFERINFLAG=BNOACCESSRECXFERINFLAG
             BNOACCESSWDFLAG=BNOACCESSRECWDFLAG
             BNOTARGETNAMEFOUND=FALSE

             IF BNOLISTBUILDBASIS=BNOLISTBUILDBASISPRIMARY THEN
              BNOTARGETNAMEFOUND=TRUE

             ELSE IF BNOLISTBUILDBASIS=BNOLISTBUILDBASISSSN THEN
              DO
               IF BNONAMEISALTPRIMARY=TRUE OR
                 (BNONAMEISALTJOINT=TRUE AND SHARE:SHARECODE<>2) THEN
                DO
                 BNOTARGETNAMEFOUND=TRUE
                END
               ELSE
                DO
                 FOR EACH SHARE NAME WITH (SHARE NAME:DEATHDATE=BNODATENULL AND
                                          (SHARE NAME:EXPIRATIONDATE=BNODATENULL OR
                                           SHARE NAME:EXPIRATIONDATE>SYSTEMDATE) AND
                                           SHARE NAME:EFFECTIVEDATE<=SYSTEMDATE)
                  DO
                   IF SHARE NAME:SSN=BNOTARGETNAMESSN AND
                      BNOSSNTARGETNAMETYPES(SHARE NAME:TYPE)=TRUE THEN
                    BNOTARGETNAMEFOUND=TRUE
                  END
                END
              END [ELSE IF PROGRAMVERSIONTOUSE=NEWVERSION]
             BNODEBUGMSG=FORMAT("ALTACCT  BNOTARGETNAMEFOUND:9",BNOTARGETNAMEFOUND)
             CALL BNODEBUGMSGADD

             IF BNOTARGETNAMEFOUND=TRUE AND
                BNOSLWARNINGFOUND=FALSE AND
                BNOSHARECOUNT<BNOSHAREARRAYMAX THEN
              CALL BNOADDTOSHARELIST
            END
          END [FOR EACH SHARE]
         UNTIL BNOSHARECOUNT>=BNOSHAREARRAYMAX
        END
       IF BNOCROSSACCTSLTYPE=BNOSLTYPELOAN AND
         (BNOPREFACCESSIDTYPE=2 OR
          BNOPREFACCESSIDTYPE=1) THEN
        DO
         FOR EACH LOAN WITH ((BNOINCLUDECLOSED=BNOTRUE OR
                             (BNOINCLUDECLOSED=BNOFALSE AND
                              LOAN:CLOSEDATE=BNODATENULL)) AND
                             (BNOINCLUDECHARGEDOFF=BNOTRUE OR
                             (BNOINCLUDECHARGEDOFF=BNOFALSE AND
                              LOAN:CHARGEOFFDATE=BNODATENULL)) AND
                              BNOEXCLUDELOANTYPEALLFLAG=BNOFALSE AND
                              BNOEXCLUDELOANTYPES(LOAN:TYPE)=BNOFALSE)

          DO
           BNOSLWARNINGFOUND=FALSE
           FOR BNOWARNINGLOOP=1 TO BNOWARNINGSMAX 
            DO
             IF BNOWARNINGSLOAN(BNOWARNINGLOOP)=TRUE AND
                ANYWARNING(LOAN,BNOWARNINGLOOP) THEN
	      DO
               BNOSLWARNINGFOUND=TRUE
	       BNODEBUGMSG=FORMAT("Acct "+ACCOUNT:NUMBER+" loan "+LOAN:ID+
                          " WARNING 999 FOUND",BNOWARNINGLOOP)
	       CALL BNODEBUGMSGADD
	       BNOWARNINGLOOP=BNOWARNINGSMAX 
	      END
            END

           IF BNOPREFACCESSIDTYPE=2 OR
             (BNOPREFACCESSIDTYPE=1 AND BNOPREFACCESSID=LOAN:ID) THEN
            DO
             BNOCROSSACCTFLAG=BNOTRUE
             BNOACCESSIQFLAG=BNOACCESSRECIQFLAG
             BNOACCESSXFEROUTFLAG=BNOACCESSRECXFEROUTFLAG
             BNOACCESSXFERINFLAG=BNOACCESSRECXFERINFLAG
             BNOACCESSWDFLAG=BNOACCESSRECWDFLAG
             BNOTARGETNAMEFOUND=FALSE

             IF BNOLISTBUILDBASIS=BNOLISTBUILDBASISPRIMARY THEN
              BNOTARGETNAMEFOUND=TRUE
             ELSE IF BNOLISTBUILDBASIS=BNOLISTBUILDBASISSSN THEN
              DO
               IF BNONAMEISALTPRIMARY=TRUE THEN
                DO
                 BNOTARGETNAMEFOUND=TRUE
                END
               ELSE
                DO
                 FOR EACH LOAN NAME WITH ((LOAN NAME:EXPIRATIONDATE=BNODATENULL OR
                                           LOAN NAME:EXPIRATIONDATE>SYSTEMDATE) AND
                                           LOAN NAME:DEATHDATE=BNODATENULL AND
                                           LOAN NAME:EFFECTIVEDATE<=SYSTEMDATE)
                  DO
                   IF LOAN NAME:SSN=BNOTARGETNAMESSN AND
                      BNOSSNTARGETNAMETYPES(LOAN NAME:TYPE)=TRUE THEN
                    BNOTARGETNAMEFOUND=TRUE
                  END
                END
              END [IF PROGRAMVERSIONTOUSE=NEWVERSION]
             IF BNOTARGETNAMEFOUND=TRUE AND
                BNOSLWARNINGFOUND=FALSE AND
                BNOLOANCOUNT<BNOLOANARRAYMAX THEN
              CALL BNOADDTOLOANLIST
            END
          END
         UNTIL BNOLOANCOUNT>=BNOLOANARRAYMAX
        END
      END
    END
  END
END

PROCEDURE BNOFINDSHAREACCT
[* Determine if the account and Share ID are already in the array
**
** PASS    BNOFINDACCTNUM    Account trying to match
** PASS    BNOFINDID         Share ID trying to match
** RETURN  BNOSLIDFOUND      BOOLEAN - Found?
** RETURN  BNOFINDINDEX      Index of array element which matched
*]
 BNOFINDINDEX=0
 BNOSLIDFOUND=BNOFALSE
 BNOSLLOOP=1
 WHILE (BNOSLIDFOUND=BNOFALSE AND BNOSLLOOP<=BNOSHARECOUNT)
  DO
   IF BNOFINDID=BNOSHAREID(BNOSLLOOP) AND
      BNOFINDACCTNUM=BNOSHAREACCTNUM(BNOSLLOOP) THEN
    DO
     BNOSLIDFOUND=BNOTRUE
     BNOFINDINDEX=BNOSLLOOP
    END
   BNOSLLOOP=BNOSLLOOP+1
  END
END

PROCEDURE BNOBUILDLOANLIST
[* Build a list of eligible loans
*]

 CALL BNOSETSERVICELISTS
 CALL BNOSETEXCLUDELOANLIST
 BNOLOANCOUNT=0
 BNOTOTALLOANBALANCE=$0.00

 FOR EACH LOAN WITH ((BNOINCLUDECLOSED=BNOTRUE OR
                     (BNOINCLUDECLOSED=BNOFALSE AND
                      LOAN:CLOSEDATE=BNODATENULL)) AND
                     (BNOINCLUDECHARGEDOFF=BNOTRUE OR
                     (BNOINCLUDECHARGEDOFF=BNOFALSE AND
                      LOAN:CHARGEOFFDATE=BNODATENULL)) AND
                      BNOEXCLUDELOANTYPEALLFLAG=BNOFALSE AND
                      BNOEXCLUDELOANTYPES(LOAN:TYPE)=BNOFALSE)
  DO
   BNOCROSSACCTFLAG=BNOFALSE
   BNOACCESSIQFLAG=BNOTRUE
   BNOACCESSXFEROUTFLAG=BNOTRUE
   BNOACCESSXFERINFLAG=BNOTRUE
   BNOACCESSWDFLAG=BNOTRUE
   BNOALLOWSLFLAG=FALSE
   BNOTARGETNAMEFOUND=FALSE
   BNOSLWARNINGFOUND=FALSE

   FOR BNOWARNINGLOOP=1 TO BNOWARNINGSMAX 
    DO
     IF BNOWARNINGSSHARE(BNOWARNINGLOOP)=TRUE AND
        ANYWARNING(LOAN,BNOWARNINGLOOP) THEN
      DO
       BNOSLWARNINGFOUND=TRUE
       BNODEBUGMSG=FORMAT("Acct "+ACCOUNT:NUMBER+" loan "+LOAN:ID+
                          " WARNING 999 FOUND",BNOWARNINGLOOP)
       CALL BNODEBUGMSGADD
       BNOWARNINGLOOP=BNOWARNINGSMAX 
      END
    END

   IF BNOLISTBUILDBASIS=BNOLISTBUILDBASISPRIMARY THEN
    BNOTARGETNAMEFOUND=TRUE
   ELSE IF BNOLISTBUILDBASIS=BNOLISTBUILDBASISSSN THEN
    DO
     IF BNONAMEISACCTPRIMARY=TRUE  THEN
      DO
       BNOTARGETNAMEFOUND=TRUE
      END
     ELSE
      DO
       FOR EACH LOAN NAME WITH (LOAN NAME:DEATHDATE=BNODATENULL AND
      (LOAN NAME:EXPIRATIONDATE=BNODATENULL OR
       LOAN NAME:EXPIRATIONDATE>SYSTEMDATE) AND
       LOAN NAME:EFFECTIVEDATE<=SYSTEMDATE)
        DO
         IF LOAN NAME:SSN=BNOTARGETNAMESSN AND
            BNOSSNTARGETNAMETYPES(LOAN NAME:TYPE)=TRUE THEN
          BNOTARGETNAMEFOUND=TRUE
        END UNTIL BNOTARGETNAMEFOUND=TRUE

      END [FOR EACH LOAN NAME]
    END [IF BNOLISTBUILDBASIS=BNOLISTBUILDBASISSSN]

   IF BNOTARGETNAMEFOUND=TRUE THEN
    BNOALLOWSLFLAG=TRUE

   IF BNOALLOWSLFLAG=TRUE AND
      BNOSLWARNINGFOUND=FALSE THEN
    CALL BNOADDTOLOANLIST
  END
 UNTIL BNOLOANCOUNT>=BNOLOANARRAYMAX

 IF BNOCROSSACCTACCESS=BNOTRUE THEN
  DO
   BNOCROSSACCTSLTYPE=BNOSLTYPELOAN
   CALL BNOADDCROSSACCOUNTS
  END
END

PROCEDURE BNOADDTOLOANLIST
[* Check the current loan targeted for eligibility and
** if eligible, then add to the array.
*]
 CALL BNOCHECKUSERHBENABLE

[Check service codes]
 BNOSERVICEXFERINFLAG=BNOFALSE
 BNOSERVICEXFEROUTFLAG=BNOFALSE
 BNOSERVICEWDFLAG=BNOFALSE
 IF BNOSERVICEXFERINALLFLAG=BNOTRUE THEN
  BNOSERVICEXFERINFLAG=BNOTRUE
 IF BNOSERVICEXFEROUTALLFLAG=BNOTRUE THEN
  BNOSERVICEXFEROUTFLAG=BNOTRUE
 IF BNOSERVICEWDALLFLAG=BNOTRUE THEN
  BNOSERVICEWDFLAG=BNOTRUE

 BNOSVCCODELOOP=1
 WHILE (BNOSERVICEXFERINFLAG=BNOFALSE OR
        BNOSERVICEXFEROUTFLAG=BNOFALSE OR
        BNOSERVICEWDFLAG=BNOFALSE) AND
        BNOSVCCODELOOP<=BNOSVCCODEMAX
  DO
   IF BNOSERVICEXFERINLIST(BNOSVCCODELOOP)=BNOTRUE THEN
    DO
     IF ANYSERVICE(LOAN,BNOSVCCODELOOP) THEN
      BNOSERVICEXFERINFLAG=BNOTRUE
    END
   IF BNOSERVICEXFEROUTLIST(BNOSVCCODELOOP)=BNOTRUE THEN
    DO
     IF ANYSERVICE(LOAN,BNOSVCCODELOOP) THEN
      BNOSERVICEXFEROUTFLAG=BNOTRUE
    END
   IF BNOSERVICEWDLIST(BNOSVCCODELOOP)=BNOTRUE THEN
    DO
     IF ANYSERVICE(LOAN,BNOSVCCODELOOP) THEN
      BNOSERVICEWDFLAG=BNOTRUE
    END
   BNOSVCCODELOOP=BNOSVCCODELOOP+1
  END

 IF BNOSERVICEXFERINFLAG=BNOFALSE THEN
  BNOACCESSXFERINFLAG=BNOFALSE
 IF BNOSERVICEXFEROUTFLAG=BNOFALSE THEN
  BNOACCESSXFEROUTFLAG=BNOFALSE
 IF BNOSERVICEWDFLAG=BNOFALSE THEN
  BNOACCESSWDFLAG=BNOFALSE

 BNOACCESSFLAG=BNOFALSE
 IF BNOACCESSTYPE=BNOACCESSTYPEIQ AND
    BNOACCESSIQFLAG=BNOTRUE THEN
  BNOACCESSFLAG=BNOTRUE
 ELSE IF BNOACCESSTYPE=BNOACCESSTYPEXFERIN AND
         BNOACCESSXFERINFLAG=BNOTRUE THEN
  BNOACCESSFLAG=BNOTRUE
 ELSE IF BNOACCESSTYPE=BNOACCESSTYPEXFEROUT AND
         BNOACCESSXFEROUTFLAG=BNOTRUE THEN
  BNOACCESSFLAG=BNOTRUE
 ELSE IF BNOACCESSTYPE=BNOACCESSTYPEWD AND
         BNOACCESSWDFLAG=BNOTRUE THEN
  BNOACCESSFLAG=BNOTRUE

[*  Now remove access based on restrictions
*]
 IF LOAN:AVAILABLECREDIT<=$0.00 AND
   (BNOACCESSTYPE=BNOACCESSTYPEXFEROUT OR
    BNOACCESSTYPE=BNOACCESSTYPEWD) THEN
  BNOACCESSFLAG=BNOFALSE

[*  This block of code just checks for duplicates since ACCESS records
**  can point to duplicate shares/loans.
*]
 IF BNOCROSSACCTFLAG=BNOFALSE THEN
  BNOSLIDFOUND=BNOFALSE
 ELSE
  DO
   BNOFINDID=LOAN:ID
   BNOFINDACCTNUM=ACCOUNT:NUMBER
   CALL BNOFINDLOANACCT
  END

 IF BNOACCESSFLAG=BNOTRUE AND BNOSLIDFOUND=BNOFALSE THEN
  DO
   BNOLOANCOUNT=BNOLOANCOUNT+1

   BNOLOANXACCTPRIMARYNAME(BNOLOANCOUNT)=""
   BNOLOANEFFECTIVEBAL(BNOLOANCOUNT)=$0.00

   IF BNOCROSSACCTFLAG=BNOTRUE THEN
    BNOLOANXACCTPRIMARYNAME(BNOLOANCOUNT)=NAME:LONGNAME
   BNOTOTALLOANBALANCE=BNOTOTALLOANBALANCE+LOAN:BALANCE
   BNOLOANIQFLAG(BNOLOANCOUNT)=BNOACCESSIQFLAG
   BNOLOANXFERINFLAG(BNOLOANCOUNT)=BNOACCESSXFERINFLAG
   BNOLOANXFEROUTFLAG(BNOLOANCOUNT)=BNOACCESSXFEROUTFLAG
   BNOLOANWDFLAG(BNOLOANCOUNT)=BNOACCESSWDFLAG
   BNOLOANACCTNUM(BNOLOANCOUNT)=ACCOUNT:NUMBER
   BNOLOANID(BNOLOANCOUNT)=LOAN:ID
   BNOLOANTYPE(BNOLOANCOUNT)=LOAN:TYPE
   BNOLOANDESC(BNOLOANCOUNT)=LOAN:DESCRIPTION
   BNOLOANBALANCE(BNOLOANCOUNT)=LOAN:BALANCE
   BNOLOANDUEDATE(BNOLOANCOUNT)=LOAN:DUEDATE
   BNOLOANPAYMENT(BNOLOANCOUNT)=LOAN:PAYMENT
   BNOLOANPAYMENTDUE(BNOLOANCOUNT)=LOAN:PAYMENTDUE
   BNOLOANPASTDUEAMOUNT(BNOLOANCOUNT)=LOAN:PASTDUEAMOUNT
   CALL BNOFINDLOANPMTBUCKETAMT
   BNOLOANPMTBUCKETAMT(BNOLOANCOUNT)=BNOPMTBUCKETAMT
   BNOLOANLOANCODE(BNOLOANCOUNT)=LOAN:LOANCODE
   BNOLOANCREDITLIMIT(BNOLOANCOUNT)=LOAN:CREDITLIMIT
   BNOLOANEFFECTIVEBAL(BNOLOANCOUNT)=LOAN:BALANCE
   IF LOAN:INTERESTTYPE>9 AND LOAN:CLOSEDATE=BNODATENULL THEN
    BNOLOANEFFECTIVEBAL(BNOLOANCOUNT)=BNOLOANEFFECTIVEBAL(BNOLOANCOUNT)+
     LOAN:INTERESTDUE+LOAN:LATECHARGEDUE
   BNOLOANAVAILCREDIT(BNOLOANCOUNT)=LOAN:AVAILABLECREDIT
   BNOLOANNICKNAME(BNOLOANCOUNT)=LOAN:NICKNAME
   BNOLOANOPENDATE(BNOLOANCOUNT)=LOAN:OPENDATE
   BNOLOANCLOSEDATE(BNOLOANCOUNT)=LOAN:CLOSEDATE
   BNOLOANCHARGEOFFDATE(BNOLOANCOUNT)=LOAN:CHARGEOFFDATE
  END
END

PROCEDURE BNOFINDLOANACCT
[* Check if the current loan being evaluated is already in the
** list of eligible loans. If not, then add it.
**
** PASS    BNOFINDACCTNUM    Account trying to match
** PASS    BNOFINDID         Loan ID trying to match
** RETURN  BNOSLIDFOUND      BOOLEAN - Found?
** RETURN  BNOFINDINDEX      Index of array element which matched
*]
 BNOFINDINDEX=0
 BNOSLIDFOUND=BNOFALSE
 BNOSLLOOP=1
 WHILE (BNOSLIDFOUND=BNOFALSE AND BNOSLLOOP<=BNOLOANCOUNT)
  DO
   IF BNOFINDID=BNOLOANID(BNOSLLOOP) AND
      BNOFINDACCTNUM=BNOLOANACCTNUM(BNOSLLOOP)THEN
    DO
     BNOSLIDFOUND=BNOTRUE
     BNOFINDINDEX=BNOSLLOOP
    END
   BNOSLLOOP=BNOSLLOOP+1
  END
END

PROCEDURE BNOFINDLOANPMTBUCKETAMT
[* BNOLOANPAYMENT value from the pre-built loan information array may not
** be accurate when loan is delinquent. Some clients may choose not to
** display BNOLOANPAYMENTDUE as includes payment + any delinquent amount.
** Provide another option to display next Payment based on PMTBUCKETS.
** Clients now have an option to choose from BNOLOANPAYMENT,
** BNOLOANPAYMENTDUE or BNOLOANPMTBUCKETAMT to display in Payment column.
** Default remains BNOLOANPAYMENT.
]
 BNOPMTBUCKETAMT=$0.00
 IF LOAN:DUEDATE>=LOAN:PMTBUCKETDUEDATE:1 OR
    LOAN:PMTBUCKETDUEDATE:1='--/--/--' THEN
  BNOPMTBUCKETAMT=LOAN:PAYMENT
 ELSE
  DO
   BNOLOCALLOOP=1
   BNOFOUND=BNOFALSE
   WHILE BNOFOUND=BNOFALSE AND BNOLOCALLOOP<=7
    DO
     IF LOAN:DUEDATE>=LOAN:PMTBUCKETDUEDATE:(BNOLOCALLOOP) AND
        LOAN:PMTBUCKETDUEDATE:(BNOLOCALLOOP)<>'--/--/--' THEN
      DO
       BNOPMTBUCKETAMT=LOAN:PMTBUCKETAMOUNT:(BNOLOCALLOOP)
       BNOFOUND=BNOTRUE
      END
     BNOLOCALLOOP=BNOLOCALLOOP+1
    END
  END
END

PROCEDURE BNOSETSERVICELISTS
[* Create boolean arrays of service codes for xfer in, xfer out & WD
** Service code values are pulled from system parameters
**  RETURN  BNOSERVICEXFERINLIST(a)  Boolean array of xfer in svc codes
**  RETURN  BNOSERVICEXFEROUTLIST(a)  Boolean array of xfer out svc codes
**  RETURN  BNOSERVICEWDLIST(a)  Boolean array of svc codes for WD
*]

 IF BNOSERVICELISTSETFLAG=BNOFALSE THEN
  DO
   LELISTINPUT=GETDATACHARACTER(GETPARAMSYMXCHCLSERVICESXIN,BNOSYMXINSTANCE,BNOSYMXCLIENTNUM)
   CALL LISTEXPAND
   BNOSERVICEXFERINALLFLAG=LEALLFLAG
   FOR BNOSVCCODELOOP=0 TO BNOSVCCODEMAX
    DO
     BNOSERVICEXFERINLIST(BNOSVCCODELOOP)=LELIST(BNOSVCCODELOOP)
    END

   LELISTINPUT=GETDATACHARACTER(GETPARAMSYMXCHCLSERVICESXOUT,BNOSYMXINSTANCE,BNOSYMXCLIENTNUM)
   CALL LISTEXPAND
   BNOSERVICEXFEROUTALLFLAG=LEALLFLAG
   FOR BNOSVCCODELOOP=0 TO BNOSVCCODEMAX
    DO
     BNOSERVICEXFEROUTLIST(BNOSVCCODELOOP)=LELIST(BNOSVCCODELOOP)
    END

   LELISTINPUT=GETDATACHARACTER(GETPARAMSYMXCHCLSERVICESWD,BNOSYMXINSTANCE,BNOSYMXCLIENTNUM)
   CALL LISTEXPAND
   BNOSERVICEWDALLFLAG=LEALLFLAG
   FOR BNOSVCCODELOOP=0 TO BNOSVCCODEMAX
    DO
     BNOSERVICEWDLIST(BNOSVCCODELOOP)=LELIST(BNOSVCCODELOOP)
    END
   BNOSERVICELISTSETFLAG=BNOTRUE
  END
END

PROCEDURE BNOSETEXCLUDESHARELIST
[* Build a list of invalid Share types
** PASS    BNOINFOEXCLUDESHARETYPELIST  List of invalid Share types in list format
** RETURN  BNOEXCLUDESHARETYPES(a) Boolean array of invalid share types
** RETURN  BNOEXCLUDESHARETYPEALLFLAG Boolean - Exclude all share types?
*]
 IF BNOEXCLUDESHARELISTSETFLAG=BNOFALSE THEN
  DO
   LELISTINPUT=BNOEXCLUDESHARETYPELIST
   CALL LISTEXPAND
   BNOEXCLUDESHARETYPEALLFLAG=LEALLFLAG
   FOR BNOSLLOOP=0 TO BNOSLTYPEMAX
    DO
     BNOEXCLUDESHARETYPES(BNOSLLOOP)=LELIST(BNOSLLOOP)
    END
   BNOEXCLUDESHARELISTSETFLAG=BNOTRUE
  END
END

PROCEDURE BNOSETEXCLUDELOANLIST
[* Build a list of invalid Loan types
** PASS    BNOINFOEXCLUDELOANTYPELIST  List of invalid loan types in list format
** RETURN  BNOEXCLUDELOANTYPES(a) Boolean array of invalid loan types
** RETURN  BNOEXCLUDELOANTYPEALLFLAG Boolean - Exclude all loan types?
*]
 IF BNOEXCLUDELOANLISTSETFLAG=BNOFALSE THEN
  DO
   LELISTINPUT=BNOEXCLUDELOANTYPELIST
   CALL LISTEXPAND
   BNOEXCLUDELOANTYPEALLFLAG=LEALLFLAG
   FOR BNOSLLOOP=0 TO BNOSLTYPEMAX
    DO
     BNOEXCLUDELOANTYPES(BNOSLLOOP)=LELIST(BNOSLLOOP)
    END
   BNOEXCLUDELOANLISTSETFLAG=BNOTRUE
  END
END

PROCEDURE BNOSETUSERHBENABLE
[* Get the level of user access from the current
** Preference Record accessed
** RETURN  BNOUSERHBENABLE Preference HB Enable state
*]
 BNOUSERHBENABLE=BNOHBENABLEIQ [0 = IQ only (default)]
 FOR EACH PREFERENCE WITH (PREFERENCE:LOCATOR=@PREFLOCATOR)
  DO 
   BNOUSERHBENABLE=PREFERENCE:HBENABLE
  END
END

PROCEDURE BNOCHECKUSERHBENABLE
[* Set the Preference access flags accordingly based upon the
** current HB Enable setting. HB Enable WD & Transfers is assumed
** and all flags defaulted to TRUE unless otherwise restricted
*]
 IF BNOUSERHBENABLE=BNOHBENABLEIQ THEN
  DO
   BNOACCESSXFEROUTFLAG=BNOFALSE
   BNOACCESSXFERINFLAG=BNOFALSE
   BNOACCESSWDFLAG=BNOFALSE
  END
 ELSE IF BNOUSERHBENABLE=BNOHBENABLEXF THEN
  BNOACCESSWDFLAG=BNOFALSE
END

