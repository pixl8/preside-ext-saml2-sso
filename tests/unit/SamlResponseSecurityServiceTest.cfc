component extends="testbox.system.BaseSpec" {

	function run() {
		describe( "storeAuthnRequestId() / consumeAuthnRequestId()", function(){
			it( "should consume a previously stored request id once", function(){
				var svc       = _getService();
				var requestId = "a" & LCase( CreateUUId() ).reReplace( "[^a-z0-9]", "", "all" );

				svc.storeAuthnRequestId( requestId );

				expect( svc.consumeAuthnRequestId( requestId ) ).toBeTrue();
				expect( svc.consumeAuthnRequestId( requestId ) ).toBeFalse();
			} );

			it( "should return false for an unknown request id", function(){
				var svc = _getService();

				expect( svc.consumeAuthnRequestId( "aunknownrequestid" ) ).toBeFalse();
			} );

			it( "should return false for an empty request id", function(){
				var svc = _getService();

				expect( svc.consumeAuthnRequestId( "" ) ).toBeFalse();
			} );

			it( "should persist pending request ids through the pending authn request DAO", function(){
				var pendingDao = _getFakePendingAuthnRequestDao();
				var svc        = _getService( pendingAuthnRequestDao=pendingDao );
				var requestId  = "a" & LCase( CreateUUId() ).reReplace( "[^a-z0-9]", "", "all" );

				svc.storeAuthnRequestId( requestId );

				expect( pendingDao.dataExists( filter={ request_id=requestId } ) ).toBeTrue();
			} );

			it( "should return false for an expired pending request id", function(){
				var pendingDao = _getFakePendingAuthnRequestDao();
				var svc        = _getService( pendingAuthnRequestDao=pendingDao );
				var requestId  = "a" & LCase( CreateUUId() ).reReplace( "[^a-z0-9]", "", "all" );

				pendingDao.insertData( {
					  request_id = requestId
					, expires    = DateAdd( "n", -1, Now() )
				} );

				expect( svc.consumeAuthnRequestId( requestId ) ).toBeFalse();
			} );
		} );

		describe( "registerAssertion()", function(){
			it( "should accept an assertion id the first time and reject a replay", function(){
				var svc          = _getService();
				var assertionId  = "a" & LCase( CreateUUId() ).reReplace( "[^a-z0-9]", "", "all" );
				var notOnOrAfter = DateAdd( "n", 10, Now() );

				expect( svc.registerAssertion( assertionId=assertionId, notOnOrAfter=notOnOrAfter ) ).toBeTrue();
				expect( svc.registerAssertion( assertionId=assertionId, notOnOrAfter=notOnOrAfter ) ).toBeFalse();
			} );

			it( "should return false for an empty assertion id", function(){
				var svc = _getService();

				expect( svc.registerAssertion( assertionId="", notOnOrAfter=DateAdd( "n", 10, Now() ) ) ).toBeFalse();
			} );

			it( "should return false when insert fails due to a duplicate key race", function(){
				var dao = _getFakeUsedAssertionDao();
				dao.insertData = function() {
					throw( type="database", message="Duplicate entry" );
				};

				var svc = _getService( usedAssertionDao=dao );

				expect( svc.registerAssertion(
					  assertionId  = "a" & LCase( CreateUUId() ).reReplace( "[^a-z0-9]", "", "all" )
					, notOnOrAfter = DateAdd( "n", 10, Now() )
				) ).toBeFalse();
			} );
		} );
	}

	private any function _getService(
		  any pendingAuthnRequestDao = _getFakePendingAuthnRequestDao()
		, any usedAssertionDao       = _getFakeUsedAssertionDao()
	) {
		return new samlIdProvider.saml.response.SamlResponseSecurityService(
			  pendingAuthnRequestDao = arguments.pendingAuthnRequestDao
			, usedAssertionDao       = arguments.usedAssertionDao
		);
	}

	private any function _getFakePendingAuthnRequestDao() {
		var rows = {};

		return {
			  deleteData = function( any filter, struct filterParams={} ) {
				if ( IsStruct( arguments.filter ?: "" ) ) {
					var requestId = arguments.filter.request_id ?: "";
					if ( Len( requestId ) && StructKeyExists( rows, requestId ) ) {
						StructDelete( rows, requestId );
						return 1;
					}
					return 0;
				}

				var sql = arguments.filter ?: "";
				if ( FindNoCase( "request_id = :request_id", sql ) ) {
					var requestId = arguments.filterParams.request_id ?: "";
					var cutoff    = arguments.filterParams.expires ?: Now();
					if ( StructKeyExists( rows, requestId ) && rows[ requestId ] >= cutoff ) {
						StructDelete( rows, requestId );
						return 1;
					}
					return 0;
				}

				if ( FindNoCase( "expires < :expires", sql ) ) {
					var cutoff = arguments.filterParams.expires ?: Now();
					var deleted = 0;
					for( var requestId in StructKeyArray( rows ) ) {
						if ( rows[ requestId ] < cutoff ) {
							StructDelete( rows, requestId );
							deleted++;
						}
					}
					return deleted;
				}

				return 0;
			  }
			, dataExists = function( required struct filter ) {
				return StructKeyExists( rows, arguments.filter.request_id ?: "" );
			  }
			, insertData = function( required struct data ) {
				rows[ arguments.data.request_id ] = arguments.data.expires ?: Now();
				return CreateUUId();
			  }
		};
	}

	private any function _getFakeUsedAssertionDao() {
		var ids = {};

		return {
			  deleteData = function() {
				return 0;
			  }
			, dataExists = function( required struct filter ) {
				return StructKeyExists( ids, arguments.filter.assertion_id ?: "" );
			  }
			, insertData = function( required struct data ) {
				ids[ arguments.data.assertion_id ] = arguments.data.expires ?: true;
				return CreateUUId();
			  }
		};
	}

}
