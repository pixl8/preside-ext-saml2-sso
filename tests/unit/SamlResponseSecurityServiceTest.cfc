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

			it( "should persist pending request ids through sessionStorage", function(){
				var sessionStorage = _getFakeSessionStorage();
				var svc            = _getService( sessionStorage=sessionStorage );
				var requestId      = "a" & LCase( CreateUUId() ).reReplace( "[^a-z0-9]", "", "all" );

				svc.storeAuthnRequestId( requestId );

				var stored = sessionStorage.getVar( name="_saml2PendingAuthnRequests", default={} );
				expect( stored ).toBeStruct();
				expect( stored ).toHaveKey( requestId );
			} );
		} );

		describe( "registerAssertion()", function(){
			it( "should accept an assertion id the first time and reject a replay", function(){
				var svc         = _getService();
				var assertionId = "a" & LCase( CreateUUId() ).reReplace( "[^a-z0-9]", "", "all" );
				var notOnOrAfter = DateAdd( "n", 10, Now() );

				expect( svc.registerAssertion( assertionId=assertionId, notOnOrAfter=notOnOrAfter ) ).toBeTrue();
				expect( svc.registerAssertion( assertionId=assertionId, notOnOrAfter=notOnOrAfter ) ).toBeFalse();
			} );

			it( "should return false for an empty assertion id", function(){
				var svc = _getService();

				expect( svc.registerAssertion( assertionId="", notOnOrAfter=DateAdd( "n", 10, Now() ) ) ).toBeFalse();
			} );
		} );
	}

	private any function _getService( any sessionStorage=_getFakeSessionStorage() ) {
		return new samlIdProvider.saml.response.SamlResponseSecurityService(
			  cachebox       = _getFakeCachebox()
			, sessionStorage = arguments.sessionStorage
		);
	}

	private any function _getFakeCachebox() {
		var cache = _getFakeCache();

		return {
			  cacheExists = function( required string name ) {
				return true;
			  }
			, getCache = function( required string name ) {
				return cache;
			  }
			, addCache = function( required any cache ) {
				return arguments.cache;
			  }
		};
	}

	private any function _getFakeCache() {
		var data = {};

		return {
			  get = function( required string key ) {
				if ( StructKeyExists( data, arguments.key ) ) {
					return data[ arguments.key ];
				}
				return JavaCast( "null", 0 );
			  }
			, set = function( required string key, required any value, numeric timeout=20 ) {
				data[ arguments.key ] = arguments.value;
			  }
		};
	}

	private any function _getFakeSessionStorage() {
		var data = {};

		return {
			  getVar = function( required string name, any default="" ) {
				if ( StructKeyExists( data, arguments.name ) ) {
					return data[ arguments.name ];
				}
				return arguments.default;
			  }
			, setVar = function( required string name, required any value ) {
				data[ arguments.name ] = arguments.value;
			  }
			, deleteVar = function( required string name ) {
				return StructDelete( data, arguments.name, true );
			  }
		};
	}

}
